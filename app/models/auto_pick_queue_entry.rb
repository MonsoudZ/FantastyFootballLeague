class AutoPickQueueEntry < ApplicationRecord
  REORDER_POSITION_OFFSET = 10_000

  belongs_to :draft, touch: true
  belongs_to :fantasy_team
  belongs_to :player

  scope :ordered, -> { order(:queue_position, :created_at) }
  scope :for_team, ->(fantasy_team) { where(fantasy_team_id: fantasy_team.id) }

  validates :queue_position, numericality: { only_integer: true, greater_than_or_equal_to: 1 }
  validates :queue_position, uniqueness: { scope: %i[draft_id fantasy_team_id] }
  validates :player_id, uniqueness: { scope: %i[draft_id fantasy_team_id], message: "is already queued for this team" }

  validate :draft_is_pick_based
  validate :team_belongs_to_draft_league
  validate :team_has_draft_slot
  validate :player_not_already_taken

  before_validation :assign_queue_position, on: :create
  after_destroy_commit :resequence_team_queue

  def self.resequence_team!(draft_id:, fantasy_team_id:)
    ordered_entry_ids = where(draft_id:, fantasy_team_id:).order(:queue_position, :id).pluck(:id)
    reorder_team!(draft_id:, fantasy_team_id:, ordered_entry_ids:)
  end

  def self.reorder_team!(draft_id:, fantasy_team_id:, ordered_entry_ids:)
    return if ordered_entry_ids.blank?

    relation = where(draft_id:, fantasy_team_id:)
    expected_ids = relation.order(:queue_position, :id).pluck(:id)
    return unless expected_ids.sort == ordered_entry_ids.sort

    transaction do
      timestamp = Time.current
      relation.find_each do |entry|
        entry.update_columns(
          queue_position: entry.queue_position + REORDER_POSITION_OFFSET,
          updated_at: timestamp
        )
      end
      ordered_entry_ids.each_with_index do |entry_id, index|
        where(id: entry_id).update_all(queue_position: index + 1, updated_at: timestamp)
      end
    end
  end

  def self.remove_player_from_draft!(draft_id:, player_id:)
    team_ids = where(draft_id:, player_id:).distinct.pluck(:fantasy_team_id)
    return if team_ids.empty?

    where(draft_id:, player_id:).delete_all
    team_ids.each { |team_id| resequence_team!(draft_id:, fantasy_team_id: team_id) }
  end

  private

  def assign_queue_position
    return if queue_position.present?
    return if draft_id.blank? || fantasy_team_id.blank?

    self.queue_position = self.class.where(draft_id:, fantasy_team_id:).maximum(:queue_position).to_i + 1
  end

  def draft_is_pick_based
    return if draft.blank?
    return if draft.pick_based_draft?

    errors.add(:draft, "must be a snake or linear draft")
  end

  def team_belongs_to_draft_league
    return if draft.blank? || fantasy_team.blank?
    return if draft.league_id == fantasy_team.league_id

    errors.add(:fantasy_team, "must belong to the draft league")
  end

  def team_has_draft_slot
    return if draft.blank? || fantasy_team.blank?
    return if draft.draft_slots.exists?(fantasy_team_id: fantasy_team.id)

    errors.add(:fantasy_team, "must be part of the current draft")
  end

  def player_not_already_taken
    return if draft.blank? || player.blank?

    already_taken = draft.draft_picks.exists?(player_id: player.id) || draft.league.roster_spots.exists?(player_id: player.id)
    return unless already_taken

    errors.add(:player, "has already been taken")
  end

  def resequence_team_queue
    self.class.resequence_team!(draft_id:, fantasy_team_id:)
  end
end
