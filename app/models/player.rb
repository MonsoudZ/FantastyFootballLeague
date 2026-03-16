class Player < ApplicationRecord
  POSITIONS = %w[QB RB WR TE K DST].freeze

  has_many :roster_spots, dependent: :restrict_with_error
  has_many :league_transactions, dependent: :restrict_with_error
  has_many :waiver_claims, dependent: :restrict_with_error
  has_many :auto_pick_queue_entries, dependent: :destroy
  has_many :player_stat_lines, dependent: :nullify
  has_many :nfl_games, through: :player_stat_lines

  scope :active, -> { where(active: true) }

  validates :full_name, :nfl_team, :position, presence: true
  validates :position, inclusion: { in: POSITIONS }
  validates :external_player_id, uniqueness: true, allow_nil: true
end
