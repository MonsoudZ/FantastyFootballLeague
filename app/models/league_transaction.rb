class LeagueTransaction < ApplicationRecord
  belongs_to :league
  belongs_to :fantasy_team
  belongs_to :player
  belongs_to :performed_by, class_name: "User"

  enum :transaction_type, { add_player: 0, drop_player: 1 }, prefix: true

  validates :transaction_type, presence: true
  validate :team_belongs_to_league

  private

  def team_belongs_to_league
    return if fantasy_team.blank? || league.blank?
    return if fantasy_team.league_id == league_id

    errors.add(:fantasy_team, "must belong to this league")
  end
end
