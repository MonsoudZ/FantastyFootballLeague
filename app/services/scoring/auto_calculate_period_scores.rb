module Scoring
  class AutoCalculatePeriodScores
    class Result
      attr_reader :message, :updated_count

      def initialize(success:, message:, updated_count: 0)
        @success = success
        @message = message
        @updated_count = updated_count
      end

      def success?
        @success
      end
    end

    def initialize(league:, period_label:, season_year:, week_label:)
      @league = league
      @period_label = period_label
      @season_year = season_year
      @week_label = week_label
    end

    def call
      if league.period_scores_locked?(period_label:)
        return failure("Scores are locked for #{period_label}. Snapshot is already finalized.")
      end

      games = NflGame.where(season_year:, week_label:)
      return failure("No imported NFL games found for #{season_year} #{week_label}.") if games.none?

      stat_lines = stat_lines_for(games)
      stat_totals = stat_totals_for(stat_lines)
      updated_count = 0

      League.transaction do
        league.active_teams.includes(roster_spots: :player).find_each do |team|
          points, bench_points = score_for_team(team:, stat_totals:)
          period_score = league.period_scores.find_or_initialize_by(fantasy_team: team, period_label: period_label)
          period_score.points = points
          period_score.bench_points = bench_points
          period_score.save!
          updated_count += 1
        end
      end

      success("Auto-calculated #{updated_count} score #{'entry'.pluralize(updated_count)} for #{period_label}.", updated_count:)
    rescue ActiveRecord::RecordInvalid => error
      failure(error.record.errors.full_messages.to_sentence)
    end

    private

    attr_reader :league, :period_label, :season_year, :week_label

    def stat_lines_for(games)
      lines = PlayerStatLine.where(nfl_game_id: games.select(:id)).to_a
      calculator = Scoring::FantasyPointsCalculator.new(league:)

      PlayerStatLine.transaction do
        lines.each do |line|
          computed_points = calculator.call(stat_line: line)
          next if decimal(line.fantasy_points) == computed_points

          line.update!(fantasy_points: computed_points)
        end
      end

      lines
    end

    def stat_totals_for(lines)
      by_player_id = Hash.new { |hash, key| hash[key] = BigDecimal("0") }
      by_external_player_id = Hash.new { |hash, key| hash[key] = BigDecimal("0") }

      lines.each do |line|
        points = decimal(line.fantasy_points)
        by_player_id[line.player_id] += points if line.player_id.present?
        external_player_id = line.external_player_id.to_s.strip
        by_external_player_id[external_player_id] += points if external_player_id.present?
      end

      { by_player_id:, by_external_player_id: }
    end

    def score_for_team(team:, stat_totals:)
      points = BigDecimal("0")
      bench_points = BigDecimal("0")

      team.roster_spots.each do |spot|
        player_points = points_for_player(player: spot.player, stat_totals: stat_totals)
        if spot.slot_bench?
          bench_points += player_points
        else
          points += player_points
        end
      end

      [ points, bench_points ]
    end

    def points_for_player(player:, stat_totals:)
      by_player_id = stat_totals.fetch(:by_player_id)
      by_external_player_id = stat_totals.fetch(:by_external_player_id)

      points = if by_player_id.key?(player.id)
        by_player_id[player.id]
      elsif player.external_player_id.present?
        by_external_player_id[player.external_player_id.to_s.strip]
      end

      points || BigDecimal("0")
    end

    def decimal(value)
      BigDecimal(value.to_s.presence || "0")
    end

    def success(message, updated_count:)
      Result.new(success: true, message:, updated_count:)
    end

    def failure(message)
      Result.new(success: false, message:)
    end
  end
end
