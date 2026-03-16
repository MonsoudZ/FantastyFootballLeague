module Scoring
  class FantasyPointsCalculator
    def initialize(league:)
      @league = league
    end

    def call(stat_line:)
      points = BigDecimal("0")
      points += decimal(stat_line.passing_yards) / decimal(league.passing_yards_per_point)
      points += decimal(stat_line.passing_tds) * decimal(league.passing_td_points)
      points += decimal(stat_line.interceptions) * decimal(league.interception_points)
      points += decimal(stat_line.rushing_yards) / decimal(league.rushing_yards_per_point)
      points += decimal(stat_line.rushing_tds) * decimal(league.rushing_td_points)
      points += decimal(stat_line.receptions) * decimal(league.reception_points)
      points += decimal(stat_line.receiving_yards) / decimal(league.receiving_yards_per_point)
      points += decimal(stat_line.receiving_tds) * decimal(league.receiving_td_points)
      points += decimal(stat_line.fumbles_lost) * decimal(league.fumble_lost_points)

      points.round(2)
    end

    private

    attr_reader :league

    def decimal(value)
      BigDecimal(value.to_s.presence || "0")
    end
  end
end
