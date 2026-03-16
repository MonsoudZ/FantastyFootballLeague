class RosterSpotsController < ApplicationController
  before_action :authenticate_user!
  before_action :set_league
  before_action :set_roster_spot, only: [ :update, :destroy ]

  def create
    authorize @league, :manage?

    @roster_spot = @league.roster_spots.new(roster_spot_params)
    @roster_spot.added_by = current_user
    if params.dig(:roster_spot, :slot).blank?
      @roster_spot.slot = @roster_spot.fantasy_team&.next_open_slot_for(@roster_spot.player&.position)
    end
    if lineup_locked_for?(@roster_spot.player)
      return redirect_to league_path(@league), alert: lock_message_for(@roster_spot.player)
    end

    League.transaction do
      @roster_spot.save!
      @league.league_transactions.create!(
        fantasy_team: @roster_spot.fantasy_team,
        player: @roster_spot.player,
        performed_by: current_user,
        transaction_type: :add_player
      )
    end

    redirect_to league_path(@league), notice: "#{@roster_spot.player.full_name} added to #{@roster_spot.fantasy_team.name}."
  rescue ActiveRecord::RecordInvalid => error
    redirect_to league_path(@league), alert: error.record.errors.full_messages.to_sentence
  end

  def update
    authorize @roster_spot

    if lineup_locked_for?(@roster_spot.player)
      return redirect_to league_path(@league), alert: lock_message_for(@roster_spot.player)
    end

    if @roster_spot.update(update_roster_spot_params)
      redirect_to league_path(@league), notice: "Lineup slot updated."
    else
      redirect_to league_path(@league), alert: @roster_spot.errors.full_messages.to_sentence
    end
  end

  def destroy
    authorize @league, :manage?

    if lineup_locked_for?(@roster_spot.player)
      return redirect_to league_path(@league), alert: lock_message_for(@roster_spot.player)
    end

    League.transaction do
      @league.league_transactions.create!(
        fantasy_team: @roster_spot.fantasy_team,
        player: @roster_spot.player,
        performed_by: current_user,
        transaction_type: :drop_player
      )

      @roster_spot.destroy!
    end

    redirect_to league_path(@league), notice: "Player dropped from roster."
  rescue ActiveRecord::RecordInvalid => error
    redirect_to league_path(@league), alert: error.record.errors.full_messages.to_sentence
  end

  private

  def set_league
    @league = League.find(params[:league_id])
  end

  def set_roster_spot
    @roster_spot = @league.roster_spots.find(params[:id])
  end

  def roster_spot_params
    params.require(:roster_spot).permit(:fantasy_team_id, :player_id, :slot)
  end

  def update_roster_spot_params
    params.require(:roster_spot).permit(:slot)
  end

  def lineup_locked_for?(player)
    @league.lineup_locked_for?(player: player)
  end

  def lock_message_for(player)
    @league.lineup_lock_reason_for(player: player) || "Lineups are currently locked."
  end
end
