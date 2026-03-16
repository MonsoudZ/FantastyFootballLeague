class PeriodScoresController < ApplicationController
  before_action :authenticate_user!
  before_action :set_league

  def create
    authorize @league, :manage?

    period_label = params[:period_label].presence || @league.current_period_label
    if @league.period_scores_locked?(period_label:)
      return redirect_to league_path(@league), alert: "Scores are locked for #{period_label}."
    end

    scores_payload = params.fetch(:scores, {})
    updated_count = 0

    League.transaction do
      @league.active_teams.each do |team|
        row = scores_payload[team.id.to_s]
        next if row.blank?

        period_score = @league.period_scores.find_or_initialize_by(
          fantasy_team: team,
          period_label: period_label
        )
        period_score.points = to_decimal(row[:points])
        period_score.bench_points = to_decimal(row[:bench_points])
        period_score.save!
        updated_count += 1
      end
    end

    if updated_count.zero?
      redirect_to league_path(@league), alert: "No scores were saved."
    else
      redirect_to league_path(@league), notice: "Saved #{updated_count} score #{'entry'.pluralize(updated_count)} for #{period_label}."
    end
  rescue ActiveRecord::RecordInvalid => error
    redirect_to league_path(@league), alert: error.record.errors.full_messages.to_sentence
  end

  def auto_calculate
    authorize @league, :manage?
    period_label = auto_score_params[:period_label].presence || @league.current_period_label
    if @league.period_scores_locked?(period_label:)
      return redirect_to league_path(@league), alert: "Scores are locked for #{period_label}."
    end

    result = Scoring::AutoCalculatePeriodScores.new(
      league: @league,
      period_label: period_label,
      season_year: normalized_season_year,
      week_label: auto_score_params[:week_label].presence || @league.current_period_label
    ).call
    flash_type = result.success? ? :notice : :alert
    redirect_to league_path(@league), flash: { flash_type => result.message }
  end

  private

  def set_league
    @league = League.find(params[:league_id])
  end

  def to_decimal(value)
    BigDecimal(value.to_s.presence || "0")
  end

  def auto_score_params
    params.fetch(:auto_score, {}).permit(:period_label, :season_year, :week_label)
  end

  def normalized_season_year
    season_year = auto_score_params[:season_year].presence
    return Time.current.year if season_year.blank?

    Integer(season_year, exception: false) || Time.current.year
  end
end
