require "rails_helper"

RSpec.describe Scoring::FantasyPointsCalculator do
  describe "#call" do
    let(:calculator) { described_class.new(league: league) }
    let(:league) { League.new(name: "Scoring Test", **scoring_rules) }
    let(:scoring_rules) do
      {
        passing_yards_per_point: 20,
        passing_td_points: 5,
        interception_points: -1,
        rushing_yards_per_point: 8,
        rushing_td_points: 6,
        reception_points: 0.5,
        receiving_yards_per_point: 10,
        receiving_td_points: 7,
        fumble_lost_points: -3
      }
    end

    it "calculates fantasy points from league scoring settings" do
      points = calculator.call(stat_line: populated_stat_line)

      expect(points).to eq(BigDecimal("50.0"))
    end

    it "treats missing stats as zero" do
      stat_line = PlayerStatLine.new

      points = described_class.new(league: League.new(name: "Scoring Defaults")).call(stat_line: stat_line)

      expect(points).to eq(BigDecimal("0.0"))
    end

    def populated_stat_line
      PlayerStatLine.new(
        passing_yards: 300,
        passing_tds: 3,
        interceptions: 2,
        rushing_yards: 40,
        rushing_tds: 1,
        receptions: 4,
        receiving_yards: 50,
        receiving_tds: 1,
        fumbles_lost: 1
      )
    end
  end
end
