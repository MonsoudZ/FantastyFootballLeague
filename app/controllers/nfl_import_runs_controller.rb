class NflImportRunsController < ApplicationController
  before_action :authenticate_user!
  before_action :set_league
  before_action :set_import_run

  def retry
    authorize @league, :manage?
    return redirect_to(league_path(@league), alert: "Only failed import runs can be retried.") unless @import_run.status_failed?

    retried_run = @league.nfl_import_runs.create!(
      performed_by: current_user,
      provider_key: @import_run.provider_key,
      season_year: @import_run.season_year,
      week_label: @import_run.week_label,
      status: :pending,
      message: "NFL sync queued (retry from run ##{@import_run.id})."
    )

    Nfl::SyncWeekJob.perform_later(
      import_run_id: retried_run.id,
      season_year: retried_run.season_year,
      week_label: retried_run.week_label,
      provider_key: retried_run.provider_key,
      auto_score: auto_score_enabled?,
      period_label: retry_period_label
    )

    redirect_to league_path(@league), notice: "Retry queued for #{retried_run.season_year} #{retried_run.week_label}."
  rescue ActiveRecord::RecordInvalid => error
    redirect_to league_path(@league), alert: error.record.errors.full_messages.to_sentence
  end

  private

  def set_league
    @league = League.find(params[:league_id])
  end

  def set_import_run
    @import_run = @league.nfl_import_runs.find(params[:id])
  end

  def retry_params
    params.fetch(:retry, {}).permit(:auto_score, :period_label)
  end

  def auto_score_enabled?
    raw_value = retry_params[:auto_score]
    return true if raw_value.nil?

    ActiveModel::Type::Boolean.new.cast(raw_value)
  end

  def retry_period_label
    retry_params[:period_label].presence || @league.current_period_label
  end
end
