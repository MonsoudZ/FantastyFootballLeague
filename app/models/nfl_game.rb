class NflGame < ApplicationRecord
  enum :status, { scheduled: 0, live: 1, final: 2, postponed: 3, canceled: 4 }, prefix: true

  has_many :player_stat_lines, dependent: :destroy
  has_many :players, through: :player_stat_lines

  validates :external_game_id, :season_year, :week_label, :starts_at, :away_team_code, :home_team_code, :status, presence: true
  validates :external_game_id, uniqueness: true
  validates :season_year, numericality: { only_integer: true, greater_than_or_equal_to: 2000 }
  validates :away_score, :home_score, numericality: { only_integer: true, greater_than_or_equal_to: 0 }, allow_nil: true

  before_validation :normalize_team_codes

  private

  def normalize_team_codes
    self.away_team_code = away_team_code.to_s.strip.upcase
    self.home_team_code = home_team_code.to_s.strip.upcase
  end
end
