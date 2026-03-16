module Guillotine
  class AdvancePeriod
    class Result
      attr_reader :message

      def initialize(success:, message:)
        @success = success
        @message = message
      end

      def success?
        @success
      end
    end

    def initialize(league:, performed_by: nil)
      @league = league
      @performed_by = performed_by
    end

    def call
      return advance_standard_period unless league.elimination_mode_guillotine?

      active_teams = league.active_teams.order(:id).to_a
      return failure("At least two active teams are required to advance.") if active_teams.count < 2

      period_label = league.current_period_label
      score_lookup = league.period_scores
        .where(period_label:, fantasy_team_id: active_teams.map(&:id))
        .index_by(&:fantasy_team_id)

      missing_teams = active_teams.reject { |team| score_lookup.key?(team.id) }
      if missing_teams.any?
        return failure("Missing scores for #{period_label}: #{missing_teams.map(&:name).join(', ')}")
      end

      elimination_count = [ league.eliminate_per_period, active_teams.count - 1 ].min
      ranked_scores = rank_scores(score_lookup.values)
      eliminated_scores = ranked_scores.first(elimination_count)

      League.transaction do
        eliminated_scores.each do |period_score|
          team = period_score.fantasy_team
          team.update!(eliminated_at: Time.current)
          release_roster_to_waivers!(team) if league.waiver_on_elimination?

          league.elimination_events.create!(
            fantasy_team: team,
            period_label: period_label,
            points: period_score.points,
            bench_points: period_score.bench_points,
            reason: "Lowest scoring team in #{period_label}"
          )
        end

        league.update!(current_period_label: league.next_period_label)
      end

      names = eliminated_scores.map { |score| score.fantasy_team.name }.join(", ")
      success("Eliminated #{names}. Next scoring period: #{league.current_period_label}.")
    end

    private

    attr_reader :league, :performed_by

    def advance_standard_period
      active_teams = league.active_teams.order(:id).to_a
      return failure("At least one active team is required to advance.") if active_teams.empty?

      period_label = league.current_period_label
      score_lookup = league.period_scores
        .where(period_label:, fantasy_team_id: active_teams.map(&:id))
        .index_by(&:fantasy_team_id)
      missing_teams = active_teams.reject { |team| score_lookup.key?(team.id) }
      if missing_teams.any?
        return failure("Missing scores for #{period_label}: #{missing_teams.map(&:name).join(', ')}")
      end

      league.update!(current_period_label: league.next_period_label)
      success("Advanced from #{period_label} to #{league.current_period_label} in standard mode.")
    rescue ActiveRecord::RecordInvalid => error
      failure(error.record.errors.full_messages.to_sentence)
    end

    def rank_scores(scores)
      scores.sort_by do |score|
        if league.tiebreaker == "alphabetical_team_name"
          [ score.points.to_d, score.fantasy_team.name.downcase ]
        else
          [ score.points.to_d, score.bench_points.to_d, score.fantasy_team.name.downcase ]
        end
      end
    end

    def success(message)
      Result.new(success: true, message: message)
    end

    def failure(message)
      Result.new(success: false, message: message)
    end

    def release_roster_to_waivers!(team)
      team.roster_spots.includes(:player).find_each do |spot|
        league.league_transactions.create!(
          fantasy_team: team,
          player: spot.player,
          performed_by: transaction_user,
          transaction_type: :drop_player
        )
        spot.destroy!
      end
    end

    def transaction_user
      performed_by || league.league_memberships.role_commissioner.includes(:user).first&.user || league.users.first
    end
  end
end
