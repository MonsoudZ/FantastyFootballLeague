class AuctionNomination < ApplicationRecord
  belongs_to :draft, touch: true
  belongs_to :player
  belongs_to :nominated_by_team, class_name: "FantasyTeam"
  belongs_to :winning_fantasy_team, class_name: "FantasyTeam", optional: true

  has_many :auction_bids, dependent: :destroy

  enum :status, { open: 0, closed: 1, canceled: 2 }, prefix: true

  validates :nomination_number, numericality: { only_integer: true, greater_than_or_equal_to: 1 }
  validates :nomination_number, uniqueness: { scope: :draft_id }
  validates :player_id, uniqueness: { scope: :draft_id }
  validates :winning_bid, numericality: { only_integer: true, greater_than_or_equal_to: 0 }
  validates :opened_at, presence: true

  validate :nominated_team_belongs_to_draft_league
  validate :winning_team_belongs_to_draft_league

  scope :recent_first, -> { order(created_at: :desc) }

  def highest_bid
    auction_bids.order(bid_amount: :desc, created_at: :asc).first
  end

  def highest_bid_amount
    highest_bid&.bid_amount.to_i
  end

  private

  def nominated_team_belongs_to_draft_league
    return if draft.blank? || nominated_by_team.blank?
    return if draft.league_id == nominated_by_team.league_id

    errors.add(:nominated_by_team, "must belong to the draft league")
  end

  def winning_team_belongs_to_draft_league
    return if draft.blank? || winning_fantasy_team.blank?
    return if draft.league_id == winning_fantasy_team.league_id

    errors.add(:winning_fantasy_team, "must belong to the draft league")
  end
end
