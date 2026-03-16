module Nfl
  class SyncWeekJob < ApplicationJob
    queue_as :default

    def perform(import_run_id:, season_year:, week_label:, provider_key:, auto_score:, period_label:)
      import_run = NflImportRun.find(import_run_id)
      import_run.update!(status: :pending, message: "NFL sync in progress...", started_at: Time.current)

      client = Nfl::ClientFactory.build(provider_key: provider_key)
      import_result = Nfl::ImportWeek.new(season_year: season_year, week_label: week_label, client: client).call

      if import_result.success?
        apply_success_result(
          import_run: import_run,
          import_result: import_result,
          season_year: season_year,
          week_label: week_label,
          auto_score: auto_score,
          period_label: period_label
        )
      else
        import_run.update!(
          status: :failed,
          message: import_result.message,
          warnings: import_result.warnings,
          imported_games_count: import_result.imported_games_count,
          imported_stat_lines_count: import_result.imported_stat_lines_count,
          finished_at: Time.current
        )
      end
    rescue ActiveRecord::RecordNotFound
      nil
    rescue StandardError => error
      import_run&.update!(
        status: :failed,
        message: "NFL sync failed: #{error.message}",
        finished_at: Time.current
      )
    end

    private

    def apply_success_result(import_run:, import_result:, season_year:, week_label:, auto_score:, period_label:)
      warnings = import_result.warnings.dup
      message_fragments = [ import_result.message ]

      if ActiveModel::Type::Boolean.new.cast(auto_score)
        auto_score_result = Scoring::AutoCalculatePeriodScores.new(
          league: import_run.league,
          period_label: period_label,
          season_year: season_year,
          week_label: week_label
        ).call

        if auto_score_result.success?
          message_fragments << auto_score_result.message
        else
          warnings << "Auto-score skipped: #{auto_score_result.message}"
        end
      end

      import_run.update!(
        status: :success,
        message: message_fragments.join(" "),
        warnings: warnings,
        imported_games_count: import_result.imported_games_count,
        imported_stat_lines_count: import_result.imported_stat_lines_count,
        finished_at: Time.current
      )
    end
  end
end
