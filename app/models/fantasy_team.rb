class FantasyTeam < ApplicationRecord
  belongs_to :league
  belongs_to :user
  has_many :period_scores, dependent: :destroy
  has_many :elimination_events
  has_many :roster_spots, dependent: :destroy
  has_many :players, through: :roster_spots
  has_many :league_transactions, dependent: :destroy
  has_many :waiver_claims, dependent: :destroy
  has_many :draft_slots, dependent: :destroy
  has_many :draft_picks, dependent: :destroy
  has_many :auto_pick_queue_entries, dependent: :destroy
  has_many :auction_nominations, foreign_key: :nominated_by_team_id, inverse_of: :nominated_by_team
  has_many :auction_wins, class_name: "AuctionNomination", foreign_key: :winning_fantasy_team_id, inverse_of: :winning_fantasy_team
  has_many :auction_bids, dependent: :destroy

  scope :active, -> { where(eliminated_at: nil) }
  scope :eliminated, -> { where.not(eliminated_at: nil) }

  validates :name, presence: true, uniqueness: { scope: :league_id }
  validates :manager_name, presence: true
  validates :user, presence: true
  validates :waiver_priority_position, numericality: { only_integer: true, greater_than_or_equal_to: 1 }
  validates :waiver_priority_position, uniqueness: { scope: :league_id }
  validates :faab_balance, numericality: { only_integer: true, greater_than_or_equal_to: 0 }
  validate :user_belongs_to_league

  before_validation :assign_default_waiver_priority_position, on: :create

  def eliminated?
    eliminated_at.present?
  end

  def next_open_slot_for(position)
    preferred_slots_for(position).find { |slot_name| open_for_slot?(slot_name) }
  end

  def lineup_complete?
    RosterSpot::SLOT_CAPS.except(:bench).all? do |slot_name, required_count|
      roster_spots.where(slot: RosterSpot.slots.fetch(slot_name.to_s)).count >= required_count
    end
  end

  private

  def user_belongs_to_league
    return if user.blank? || league.blank?
    return if league.member?(user)

    errors.add(:user, "must belong to the league")
  end

  def assign_default_waiver_priority_position
    return if league.blank?
    return if will_save_change_to_waiver_priority_position?

    self.waiver_priority_position = league.fantasy_teams.maximum(:waiver_priority_position).to_i + 1
  end

  def preferred_slots_for(position)
    RosterSpot.preferred_slots_for(position) & RosterSpot.compatible_slots_for(position)
  end

  def open_for_slot?(slot_name)
    current_count = roster_spots.where(slot: RosterSpot.slots.fetch(slot_name.to_s)).count
    current_count < RosterSpot::SLOT_CAPS.fetch(slot_name)
  end
end
