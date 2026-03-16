class PlayerStatLine < ApplicationRecord
  belongs_to :nfl_game
  belongs_to :player, optional: true

  validates :external_player_id, :team_code, :position, presence: true
  validates :external_player_id, uniqueness: { scope: :nfl_game_id }
  validates :passing_yards, :passing_tds, :interceptions, :rushing_yards, :rushing_tds,
            :receptions, :receiving_yards, :receiving_tds, :fumbles_lost,
            numericality: { only_integer: true, greater_than_or_equal_to: 0 }
  validates :position, inclusion: { in: Player::POSITIONS }
  validates :fantasy_points, numericality: true, allow_nil: true

  before_validation :normalize_codes

  private

  def normalize_codes
    self.external_player_id = external_player_id.to_s.strip
    self.team_code = team_code.to_s.strip.upcase
    self.position = position.to_s.strip.upcase
  end
end
