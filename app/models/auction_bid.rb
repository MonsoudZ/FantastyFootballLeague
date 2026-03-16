class AuctionBid < ApplicationRecord
  belongs_to :auction_nomination, touch: true
  belongs_to :fantasy_team
  belongs_to :placed_by, class_name: "User"

  validates :bid_amount, numericality: { only_integer: true, greater_than: 0 }

  validate :team_belongs_to_nomination_draft
  validate :placed_by_is_league_member

  private

  def team_belongs_to_nomination_draft
    return if auction_nomination.blank? || fantasy_team.blank?
    return if auction_nomination.draft.league_id == fantasy_team.league_id

    errors.add(:fantasy_team, "must belong to this draft")
  end

  def placed_by_is_league_member
    return if auction_nomination.blank? || placed_by.blank?
    return if auction_nomination.draft.league.member?(placed_by)

    errors.add(:placed_by, "must belong to the league")
  end
end
