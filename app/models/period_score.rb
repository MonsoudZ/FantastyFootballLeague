class PeriodScore < ApplicationRecord
  belongs_to :league
  belongs_to :fantasy_team

  validates :period_label, presence: true
  validates :points, :bench_points, numericality: { greater_than_or_equal_to: 0 }
  validates :fantasy_team_id, uniqueness: { scope: [ :league_id, :period_label ] }
  validate :team_is_in_league

  private

  def team_is_in_league
    return if fantasy_team.blank? || league.blank?
    return if fantasy_team.league_id == league_id

    errors.add(:fantasy_team, "must belong to this league")
  end
end
