class Draft < ApplicationRecord
  ROUNDS_RANGE = 1..30
  PICK_SECONDS_RANGE = 15..600
  AUCTION_BUDGET_RANGE = 10..5000

  belongs_to :league
  belongs_to :started_by, class_name: "User", optional: true

  has_many :draft_slots, dependent: :destroy
  has_many :draft_picks, dependent: :destroy
  has_many :auction_nominations, dependent: :destroy
  has_many :auction_bids, through: :auction_nominations
  has_many :auto_pick_queue_entries, dependent: :destroy

  enum :status, { active: 0, completed: 1, canceled: 2 }, prefix: true
  enum :draft_type, { snake: 0, auction: 1, linear: 2 }, prefix: true

  validates :status, :draft_type, presence: true
  validates :rounds_count,
            numericality: {
              only_integer: true,
              greater_than_or_equal_to: ROUNDS_RANGE.begin,
              less_than_or_equal_to: ROUNDS_RANGE.end
            }
  validates :pick_seconds,
            numericality: {
              only_integer: true,
              greater_than_or_equal_to: PICK_SECONDS_RANGE.begin,
              less_than_or_equal_to: PICK_SECONDS_RANGE.end
            }
  validates :auction_budget,
            numericality: {
              only_integer: true,
              greater_than_or_equal_to: AUCTION_BUDGET_RANGE.begin,
              less_than_or_equal_to: AUCTION_BUDGET_RANGE.end
            }
  validates :randomize_order, :third_round_reversal, inclusion: { in: [ true, false ] }

  validate :league_has_no_other_active_draft, if: :status_active?
  validate :started_by_is_league_member

  after_create_commit :broadcast_draft_room_refresh
  after_update_commit :broadcast_draft_room_refresh

  scope :recent_first, -> { order(created_at: :desc) }
  scope :active_now, -> { status_active.recent_first }

  def total_picks
    rounds_count * draft_slots.count
  end

  def next_pick_number
    draft_picks.maximum(:pick_number).to_i + 1
  end

  def current_round_number
    team_count = draft_slots.count
    return 1 if team_count.zero?

    ((next_pick_number - 1) / team_count) + 1
  end

  def on_clock_slot_number
    return unless pick_based_draft?

    team_count = draft_slots.count
    return if team_count.zero?

    pick_number = next_pick_number
    return if pick_number > total_picks

    round = ((pick_number - 1) / team_count) + 1
    position_in_round = ((pick_number - 1) % team_count) + 1

    case draft_type
    when "linear"
      position_in_round
    when "snake"
      if snake_round_reversed?(round)
        (team_count - position_in_round) + 1
      else
        position_in_round
      end
    end
  end

  def on_clock_fantasy_team
    slot_number = on_clock_slot_number
    return if slot_number.blank?

    draft_slots.find_by(slot_number: slot_number)&.fantasy_team
  end

  def next_nomination_number
    auction_nominations.maximum(:nomination_number).to_i + 1
  end

  def next_nominating_fantasy_team
    return unless draft_type_auction?

    team_count = draft_slots.count
    return if team_count.zero?

    slot_number = ((next_nomination_number - 1) % team_count) + 1
    draft_slots.find_by(slot_number: slot_number)&.fantasy_team
  end

  def open_nomination
    auction_nominations.status_open.order(:nomination_number).first
  end

  def remaining_budget_for(fantasy_team)
    spent = auction_nominations
      .status_closed
      .where(winning_fantasy_team_id: fantasy_team.id)
      .sum(:winning_bid)
    auction_budget - spent
  end

  def complete_if_done!
    return unless draft_slots.exists?
    return unless draft_picks.count >= total_picks
    return unless status_active?

    update!(
      status: :completed,
      completed_at: Time.current,
      active_pick_deadline_at: nil,
      active_nomination_deadline_at: nil
    )
  end

  def pick_based_draft?
    draft_type_snake? || draft_type_linear?
  end

  def next_clock_deadline_at
    [ active_pick_deadline_at, active_nomination_deadline_at ].compact.min
  end

  def schedule_pick_deadline!(from: Time.current)
    unless status_active? && pick_based_draft? && draft_slots.exists? && draft_picks.count < total_picks
      return clear_pick_deadline!
    end

    deadline = from + pick_seconds.seconds
    update!(active_pick_deadline_at: deadline)
    schedule_clock_enforcement_job!(deadline)
    deadline
  end

  def schedule_nomination_deadline!(from: Time.current)
    return clear_nomination_deadline! unless status_active? && draft_type_auction? && open_nomination.present?

    deadline = from + pick_seconds.seconds
    update!(active_nomination_deadline_at: deadline)
    schedule_clock_enforcement_job!(deadline)
    deadline
  end

  def clear_pick_deadline!
    update!(active_pick_deadline_at: nil) if active_pick_deadline_at.present?
    nil
  end

  def clear_nomination_deadline!
    update!(active_nomination_deadline_at: nil) if active_nomination_deadline_at.present?
    nil
  end

  private

  def league_has_no_other_active_draft
    return if league.blank?
    return unless league.drafts.status_active.where.not(id: id).exists?

    errors.add(:status, "already has an active draft for this league")
  end

  def started_by_is_league_member
    return if started_by.blank? || league.blank?
    return if league.member?(started_by)

    errors.add(:started_by, "must belong to the league")
  end

  def snake_round_reversed?(round)
    if third_round_reversal
      return false if round == 1
      return true if round == 2 || round == 3

      round.odd?
    else
      round.even?
    end
  end

  def schedule_clock_enforcement_job!(deadline)
    Drafts::EnforceClockJob.set(wait_until: deadline).perform_later(
      draft_id: id,
      expected_deadline_at: deadline.iso8601
    )
  end

  def broadcast_draft_room_refresh
    broadcast_refresh_later_to([ league, :draft_room ])
  end
end
