class DraftsController < ApplicationController
  before_action :authenticate_user!
  before_action :set_league
  before_action :set_active_draft, only: [ :make_pick, :queue_player, :reorder_queued_player, :remove_queued_player, :start_nomination, :place_bid, :close_nomination ]

  def start
    authorize @league, :manage?

    result = Drafts::Start.new(league: @league, started_by: current_user).call
    redirect_with_result(result)
  end

  def make_pick
    authorize @league, :show?

    team = @league.fantasy_teams.find(pick_params[:fantasy_team_id])
    enforce_team_access!(team)
    player = Player.find(pick_params[:player_id])
    result = Drafts::MakePick.new(draft: @draft, fantasy_team: team, player: player, made_by: current_user).call
    redirect_with_result(result)
  end

  def queue_player
    authorize @league, :show?

    team = @league.fantasy_teams.find(queue_player_params[:fantasy_team_id])
    enforce_team_access!(team)
    player = Player.find(queue_player_params[:player_id])
    result = Drafts::QueuePlayer.new(draft: @draft, fantasy_team: team, player: player).call
    redirect_with_result(result)
  end

  def remove_queued_player
    authorize @league, :show?

    queue_entry = @draft.auto_pick_queue_entries.find(remove_queued_player_params[:id])
    team = @league.fantasy_teams.find(queue_entry.fantasy_team_id)
    enforce_team_access!(team)
    result = Drafts::RemoveQueuedPlayer.new(queue_entry: queue_entry).call
    redirect_with_result(result)
  end

  def reorder_queued_player
    authorize @league, :show?

    if reorder_queued_player_params[:ordered_entry_ids].present?
      team = @league.fantasy_teams.find(reorder_queued_player_params[:fantasy_team_id])
      enforce_team_access!(team)
      result = Drafts::ReorderQueuedPlayers.new(
        draft: @draft,
        fantasy_team: team,
        ordered_entry_ids: reorder_queued_player_params[:ordered_entry_ids]
      ).call
    else
      queue_entry = @draft.auto_pick_queue_entries.find(reorder_queued_player_params[:id])
      team = @league.fantasy_teams.find(queue_entry.fantasy_team_id)
      enforce_team_access!(team)
      result = Drafts::ReorderQueuedPlayer.new(
        queue_entry: queue_entry,
        direction: reorder_queued_player_params[:direction]
      ).call
    end

    redirect_with_result(result)
  end

  def start_nomination
    authorize @league, :show?

    team = @league.fantasy_teams.find(start_nomination_params[:fantasy_team_id])
    enforce_team_access!(team)
    player = Player.find(start_nomination_params[:player_id])
    result = Drafts::StartNomination.new(draft: @draft, nominating_team: team, player: player).call
    redirect_with_result(result)
  end

  def place_bid
    authorize @league, :show?

    team = @league.fantasy_teams.find(place_bid_params[:fantasy_team_id])
    enforce_team_access!(team)
    nomination = @draft.auction_nominations.find(place_bid_params[:nomination_id])
    result = Drafts::PlaceBid.new(
      nomination: nomination,
      fantasy_team: team,
      bid_amount: place_bid_params[:bid_amount],
      placed_by: current_user
    ).call
    redirect_with_result(result)
  end

  def close_nomination
    authorize @league, :manage?

    nomination = @draft.auction_nominations.find(close_nomination_params[:nomination_id])
    result = Drafts::CloseNomination.new(nomination: nomination, closed_by: current_user).call
    redirect_with_result(result)
  end

  private

  def set_league
    @league = League.find(params[:league_id])
  end

  def set_active_draft
    @draft = @league.drafts.status_active.order(created_at: :desc).first
    return if @draft.present?

    redirect_to league_path(@league), alert: "No active draft found for this league."
  end

  def pick_params
    params.require(:draft_pick).permit(:fantasy_team_id, :player_id)
  end

  def queue_player_params
    params.require(:auto_pick_queue_entry).permit(:fantasy_team_id, :player_id)
  end

  def remove_queued_player_params
    params.require(:auto_pick_queue_entry).permit(:id)
  end

  def reorder_queued_player_params
    params.require(:auto_pick_queue_entry).permit(:id, :direction, :fantasy_team_id, ordered_entry_ids: [])
  end

  def start_nomination_params
    params.require(:auction_nomination).permit(:fantasy_team_id, :player_id)
  end

  def place_bid_params
    params.require(:auction_bid).permit(:nomination_id, :fantasy_team_id, :bid_amount)
  end

  def close_nomination_params
    params.fetch(:auction_nomination, {}).permit(:nomination_id)
  end

  def enforce_team_access!(team)
    return if policy(@league).manage?
    return if team.user_id == current_user.id

    raise Pundit::NotAuthorizedError
  end

  def redirect_with_result(result)
    flash_type = result.success? ? :notice : :alert
    redirect_to league_path(@league), flash: { flash_type => result.message }
  end
end
