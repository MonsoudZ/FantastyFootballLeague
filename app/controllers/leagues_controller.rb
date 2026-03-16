class LeaguesController < ApplicationController
  before_action :authenticate_user!
  before_action :set_league, only: [
    :show,
    :advance_period,
    :lock_period_scores,
    :sync_nfl_week,
    :update_lock,
    :update_draft_settings,
    :update_period_automation,
    :update_scoring_settings,
    :update_waiver_automation
  ]

  def index
    authorize League
    @leagues = policy_scope(League).includes(:fantasy_teams, :elimination_events).order(created_at: :desc)
  end

  def show
    authorize @league

    @teams = @league.fantasy_teams.includes(:user).order(:created_at)
    @active_teams = @teams.active
    @period_scores = @league.period_scores.where(period_label: @league.current_period_label).index_by(&:fantasy_team_id)
    @elimination_events = @league.elimination_events.includes(:fantasy_team).order(created_at: :desc)
    @new_team = @league.fantasy_teams.build
    @can_manage_league = policy(@league).manage?
    @team_owner_options = @league.users.order(:email).map { |member| [ member.name.presence || member.email, member.id ] }
    @pending_invites = @league.league_invites.active.order(created_at: :desc)
    @new_invite = @league.league_invites.build
    @new_roster_spot = @league.roster_spots.build
    @available_players = @league.available_players
    @roster_spots_by_team = @league.roster_spots.includes(:player).group_by(&:fantasy_team_id)
    @recent_transactions = @league.league_transactions.includes(:fantasy_team, :player, :performed_by).order(created_at: :desc).limit(20)
    @new_waiver_claim = @league.waiver_claims.build
    @claimable_teams = if @can_manage_league
      @active_teams
    else
      @active_teams.where(user_id: current_user.id)
    end
    @pending_waiver_claims = @league.waiver_claims
      .status_pending
      .includes(:player, :fantasy_team, :submitted_by)
      .order(:window_closes_at, :created_at)
    @recent_import_runs = @league.nfl_import_runs.includes(:performed_by).order(created_at: :desc).limit(12)
    latest_successful_import_run = @league.nfl_import_runs.status_success.order(created_at: :desc).first
    @default_auto_score_season_year = latest_successful_import_run&.season_year || Time.current.year
    @default_auto_score_week_label = latest_successful_import_run&.week_label || @league.current_period_label
    @default_sync_season_year = latest_successful_import_run&.season_year || Time.current.year
    @default_sync_week_label = latest_successful_import_run&.week_label || @league.current_period_label
    @default_sync_period_label = @league.current_period_label
    @default_sync_auto_score = true
    @default_sync_provider_key = ENV.fetch("NFL_PROVIDER", "file")
    @next_waiver_auto_process_at = @league.next_waiver_auto_process_at
    @next_period_auto_finalize_at = @league.next_period_auto_finalize_at
    @current_period_score_snapshot = @league.period_score_snapshot_for(period_label: @league.current_period_label)
    @recent_period_scores = @league.period_scores.includes(:fantasy_team).order(updated_at: :desc).limit(30)
    @draft = @league.drafts
      .includes(
        :draft_slots,
        { draft_picks: [ :fantasy_team, :player, :made_by ] },
        { auction_nominations: [ :player, :nominated_by_team, :winning_fantasy_team, :auction_bids ] },
        { auto_pick_queue_entries: [ :fantasy_team, :player ] }
      )
      .recent_first
      .first
    if @draft.present?
      @draft_slots = @draft.draft_slots.includes(:fantasy_team).order(:slot_number)
      @recent_draft_picks = @draft.draft_picks.includes(:fantasy_team, :player, :made_by).order(pick_number: :desc).limit(30)
      drafted_player_ids = @draft.draft_picks.select(:player_id)
      @draft_available_players = Player.active.where.not(id: drafted_player_ids).order(:position, :full_name).limit(300)
      @open_nomination = @draft.open_nomination
      @draft_on_clock_team = @draft.on_clock_fantasy_team
      @next_nominating_team = @draft.next_nominating_fantasy_team
      @draft_team_options = if @can_manage_league
        @draft_slots.map { |slot| [ slot.fantasy_team.name, slot.fantasy_team_id ] }
      else
        @draft_slots
          .select { |slot| slot.fantasy_team.user_id == current_user.id }
          .map { |slot| [ slot.fantasy_team.name, slot.fantasy_team_id ] }
      end
      if @draft.pick_based_draft?
        queue_team_ids = @draft_team_options.map(&:last)
        @auto_pick_queue_entries_by_team_id = @draft.auto_pick_queue_entries
          .where(fantasy_team_id: queue_team_ids)
          .ordered
          .group_by(&:fantasy_team_id)
      end
    end
  end

  def new
    authorize League
    @league = League.new
  end

  def create
    authorize League
    @league = League.new(league_params)

    if @league.valid?
      League.transaction do
        @league.save!
        @league.league_memberships.create!(user: current_user, role: :commissioner)
      end
      redirect_to @league, notice: "League created."
    else
      render :new, status: :unprocessable_entity
    end
  rescue ActiveRecord::RecordInvalid
    render :new, status: :unprocessable_entity
  end

  def advance_period
    authorize @league, :advance_period?

    result = Guillotine::AdvancePeriod.new(league: @league, performed_by: current_user).call
    flash_type = result.success? ? :notice : :alert
    redirect_to league_path(@league), flash: { flash_type => result.message }
  end

  def lock_period_scores
    authorize @league, :manage?

    period_label = lock_period_score_params[:period_label].presence || @league.current_period_label
    if @league.period_scores_locked?(period_label:)
      return redirect_to(league_path(@league), alert: "Scores are already locked for #{period_label}.")
    end

    snapshot = @league.lock_period_scores!(
      period_label: period_label,
      season_year: lock_period_season_year,
      week_label: lock_period_score_params[:week_label].presence || @league.current_period_label,
      locked_by: current_user,
      source: "manual"
    )
    redirect_to league_path(@league), notice: "Locked period scores for #{snapshot.period_label}."
  rescue ActiveRecord::RecordInvalid => error
    redirect_to league_path(@league), alert: error.record.errors.full_messages.to_sentence
  end

  def sync_nfl_week
    authorize @league, :sync_nfl_week?

    provider_key = sync_params[:provider_key].presence || ENV.fetch("NFL_PROVIDER", "file")
    season_year = normalized_season_year
    week_label = sync_params[:week_label].presence || @league.current_period_label
    period_label = sync_period_label
    auto_score = auto_score_enabled?
    import_run = @league.nfl_import_runs.create!(
      performed_by: current_user,
      provider_key: provider_key,
      season_year: season_year,
      week_label: week_label,
      status: :pending,
      message: "NFL sync queued."
    )

    Nfl::SyncWeekJob.perform_later(
      import_run_id: import_run.id,
      season_year: season_year,
      week_label: week_label,
      provider_key: provider_key,
      auto_score: auto_score,
      period_label: period_label
    )

    redirect_to league_path(@league), notice: "NFL sync queued for #{season_year} #{week_label}. It will update live below."
  rescue Pundit::NotAuthorizedError
    raise
  rescue StandardError => error
    import_run&.update!(status: :failed, message: "NFL sync failed: #{error.message}", finished_at: Time.current)
    redirect_to league_path(@league), alert: "NFL sync failed: #{error.message}"
  end

  def update_lock
    authorize @league, :manage?

    if @league.update(lock_params)
      redirect_to league_path(@league), notice: "Lineup lock settings updated."
    else
      redirect_to league_path(@league), alert: @league.errors.full_messages.to_sentence
    end
  end

  def update_draft_settings
    authorize @league, :manage?

    if @league.update(draft_settings_params)
      redirect_to league_path(@league), notice: "Draft settings updated."
    else
      redirect_to league_path(@league), alert: @league.errors.full_messages.to_sentence
    end
  end

  def update_waiver_automation
    authorize @league, :manage?

    if @league.update(waiver_automation_params)
      redirect_to league_path(@league), notice: "Waiver automation settings updated."
    else
      redirect_to league_path(@league), alert: @league.errors.full_messages.to_sentence
    end
  end

  def update_period_automation
    authorize @league, :manage?

    if @league.update(period_automation_params)
      redirect_to league_path(@league), notice: "Period automation settings updated."
    else
      redirect_to league_path(@league), alert: @league.errors.full_messages.to_sentence
    end
  end

  def update_scoring_settings
    authorize @league, :manage?

    if @league.update(scoring_settings_params)
      redirect_to league_path(@league), notice: "Scoring settings updated."
    else
      redirect_to league_path(@league), alert: @league.errors.full_messages.to_sentence
    end
  end

  private

  def set_league
    @league = League.find(params[:id])
  end

  def league_params
    params.require(:league).permit(
      :name,
      :competition_phase,
      :elimination_mode,
      :draft_rounds,
      :draft_type,
      :draft_pick_seconds,
      :auction_budget,
      :draft_randomize_order,
      :draft_third_round_reversal,
      :eliminate_per_period,
      :tiebreaker,
      :waiver_on_elimination,
      :waiver_claim_mode,
      :waiver_window_hours,
      :auto_process_waivers,
      :waiver_auto_process_day_of_week,
      :waiver_auto_process_hour,
      :waiver_auto_process_minute,
      :waiver_auto_process_time_zone,
      :passing_yards_per_point,
      :passing_td_points,
      :interception_points,
      :rushing_yards_per_point,
      :rushing_td_points,
      :reception_points,
      :receiving_yards_per_point,
      :receiving_td_points,
      :fumble_lost_points,
      :auto_finalize_period,
      :period_auto_finalize_with_auto_score,
      :period_auto_finalize_with_nfl_sync,
      :period_auto_finalize_sync_provider_key,
      :period_auto_finalize_day_of_week,
      :period_auto_finalize_hour,
      :period_auto_finalize_minute,
      :period_auto_finalize_time_zone,
      :lineup_lock,
      :period_lock_at
    )
  end

  def lock_params
    params.require(:league).permit(:period_lock_at)
  end

  def draft_settings_params
    params.require(:league).permit(
      :draft_type,
      :draft_rounds,
      :draft_pick_seconds,
      :auction_budget,
      :draft_randomize_order,
      :draft_third_round_reversal
    )
  end

  def waiver_automation_params
    params.require(:league).permit(
      :auto_process_waivers,
      :waiver_auto_process_day_of_week,
      :waiver_auto_process_hour,
      :waiver_auto_process_minute,
      :waiver_auto_process_time_zone
    )
  end

  def period_automation_params
    params.require(:league).permit(
      :auto_finalize_period,
      :period_auto_finalize_with_auto_score,
      :period_auto_finalize_with_nfl_sync,
      :period_auto_finalize_sync_provider_key,
      :period_auto_finalize_day_of_week,
      :period_auto_finalize_hour,
      :period_auto_finalize_minute,
      :period_auto_finalize_time_zone
    )
  end

  def scoring_settings_params
    params.require(:league).permit(
      :passing_yards_per_point,
      :passing_td_points,
      :interception_points,
      :rushing_yards_per_point,
      :rushing_td_points,
      :reception_points,
      :receiving_yards_per_point,
      :receiving_td_points,
      :fumble_lost_points
    )
  end

  def sync_params
    params.fetch(:nfl_sync, {}).permit(:season_year, :week_label, :period_label, :provider_key, :auto_score)
  end

  def normalized_season_year
    season_year = sync_params[:season_year].presence
    return Time.current.year if season_year.blank?

    Integer(season_year, exception: false) || Time.current.year
  end

  def sync_period_label
    sync_params[:period_label].presence || @league.current_period_label
  end

  def auto_score_enabled?
    raw_value = sync_params[:auto_score]
    return true if raw_value.nil?

    ActiveModel::Type::Boolean.new.cast(raw_value)
  end

  def lock_period_score_params
    params.fetch(:period_snapshot, {}).permit(:period_label, :season_year, :week_label)
  end

  def lock_period_season_year
    season_year = lock_period_score_params[:season_year].presence
    return Time.current.year if season_year.blank?

    Integer(season_year, exception: false) || Time.current.year
  end
end
