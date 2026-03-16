class EliminationEvent < ApplicationRecord
  belongs_to :league
  belongs_to :fantasy_team

  validates :period_label, :reason, presence: true
  validates :points, :bench_points, numericality: { greater_than_or_equal_to: 0 }
end
