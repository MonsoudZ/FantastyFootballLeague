class PeriodScoreSnapshot < ApplicationRecord
  belongs_to :league
  belongs_to :locked_by, class_name: "User"

  validates :period_label, :season_year, :week_label, :source, :locked_at, presence: true
  validates :period_label, uniqueness: { scope: :league_id }
  validates :season_year, numericality: { only_integer: true, greater_than_or_equal_to: 2000 }
end
