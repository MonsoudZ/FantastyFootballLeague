class WaiverClaim < ApplicationRecord
  belongs_to :league
  belongs_to :fantasy_team
  belongs_to :player
  belongs_to :submitted_by, class_name: "User"

  enum :status, { pending: 0, canceled: 1, won: 2, lost: 3 }, prefix: true

  scope :ready_to_process, -> { status_pending.where("window_closes_at <= ?", Time.current) }

  validates :status, :window_closes_at, presence: true
  validates :bid_amount, numericality: { only_integer: true, greater_than_or_equal_to: 0 }, allow_nil: true
  validates :player_id, uniqueness: {
    scope: [ :league_id, :fantasy_team_id ],
    conditions: -> { where(status: statuses[:pending]) }
  }
  validate :team_belongs_to_league, if: :status_pending?
  validate :team_is_active, if: :status_pending?
  validate :player_is_available, if: :status_pending?
  validate :claim_inputs_match_mode, if: :status_pending?

  private

  def team_belongs_to_league
    return if fantasy_team.blank? || league.blank?
    return if fantasy_team.league_id == league_id

    errors.add(:fantasy_team, "must belong to this league")
  end

  def team_is_active
    return if fantasy_team.blank?
    return unless fantasy_team.eliminated?

    errors.add(:fantasy_team, "must be active")
  end

  def player_is_available
    return if league.blank? || player.blank?
    return unless league.roster_spots.exists?(player_id: player_id)

    errors.add(:player, "is already rostered in this league")
  end

  def claim_inputs_match_mode
    return if league.blank?

    if league.waiver_claim_mode_faab?
      errors.add(:bid_amount, "is required for FAAB waivers") if bid_amount.nil?
      return if fantasy_team.blank? || bid_amount.nil?
      return unless bid_amount > fantasy_team.faab_balance

      errors.add(:bid_amount, "cannot exceed team FAAB balance")
    else
      errors.add(:bid_amount, "must be blank for priority waivers") if bid_amount.present?
    end
  end
end
