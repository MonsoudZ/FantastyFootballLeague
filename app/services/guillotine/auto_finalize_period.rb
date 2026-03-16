module Guillotine
  class AutoFinalizePeriod
    class FinalizationError < StandardError; end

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

    def initialize(league:, performed_by:, at: Time.current)
      @league = league
      @performed_by = performed_by
      @at = at
    end

    def call
      fragments = []
      period_label = league.current_period_label
      season_year = season_year_for(period_label)

      if league.period_auto_finalize_with_nfl_sync?
        sync_result = sync_week!(season_year:, week_label: period_label)
        return sync_result unless sync_result.success?

        fragments << sync_result.message
      end

      if league.period_auto_finalize_with_auto_score?
        auto_score_result = Scoring::AutoCalculatePeriodScores.new(
          league: league,
          period_label: period_label,
          season_year: season_year,
          week_label: period_label
        ).call

        if auto_score_result.success?
          fragments << auto_score_result.message
        else
          fragments << "Auto-score skipped: #{auto_score_result.message}"
        end
      end

      League.transaction do
        if league.period_scores_locked?(period_label: period_label)
          fragments << "Period #{period_label} was already locked."
        else
          league.lock_period_scores!(
            period_label: period_label,
            season_year: season_year,
            week_label: period_label,
            locked_by: performed_by,
            source: "automation"
          )
          fragments << "Locked period scores for #{period_label}."
        end

        advance_result = Guillotine::AdvancePeriod.new(league: league, performed_by: performed_by).call
        raise FinalizationError, advance_result.message unless advance_result.success?

        fragments << advance_result.message
      end

      success(fragments.join(" "))
    rescue FinalizationError => error
      failure([ fragments.join(" "), error.message ].reject(&:blank?).join(" "))
    rescue ActiveRecord::RecordInvalid => error
      failure(error.record.errors.full_messages.to_sentence)
    end

    private

    attr_reader :league, :performed_by, :at

    def sync_week!(season_year:, week_label:)
      started_at = Time.current
      import_run = league.nfl_import_runs.create!(
        performed_by: performed_by,
        provider_key: period_sync_provider_key,
        season_year: season_year,
        week_label: week_label,
        status: :pending,
        message: "Automated NFL sync in progress...",
        started_at: started_at
      )

      client = Nfl::ClientFactory.build(provider_key: period_sync_provider_key)
      import_result = Nfl::ImportWeek.new(season_year: season_year, week_label: week_label, client: client).call

      if import_result.success?
        import_run.update!(
          status: :success,
          message: import_result.message,
          warnings: import_result.warnings,
          imported_games_count: import_result.imported_games_count,
          imported_stat_lines_count: import_result.imported_stat_lines_count,
          finished_at: Time.current
        )
        warning_suffix = import_result.warnings.any? ? " (#{import_result.warnings.count} warning#{'s' if import_result.warnings.count != 1})" : ""
        return success("NFL sync: #{import_result.message}#{warning_suffix}")
      end

      import_run.update!(
        status: :failed,
        message: import_result.message,
        warnings: import_result.warnings,
        imported_games_count: import_result.imported_games_count,
        imported_stat_lines_count: import_result.imported_stat_lines_count,
        finished_at: Time.current
      )
      failure("NFL sync failed: #{import_result.message}")
    rescue StandardError => error
      import_run&.update!(status: :failed, message: "NFL sync failed: #{error.message}", finished_at: Time.current)
      failure("NFL sync failed: #{error.message}")
    end

    def season_year_for(period_label)
      matched_run = league.nfl_import_runs.status_success.where(week_label: period_label).order(created_at: :desc).first
      return matched_run.season_year if matched_run

      league.nfl_import_runs.status_success.order(created_at: :desc).pick(:season_year) || at.year
    end

    def period_sync_provider_key
      league.period_auto_finalize_sync_provider_key.presence || ENV.fetch("NFL_PROVIDER", "file")
    end

    def success(message)
      Result.new(success: true, message: message)
    end

    def failure(message)
      Result.new(success: false, message: message)
    end
  end
end
