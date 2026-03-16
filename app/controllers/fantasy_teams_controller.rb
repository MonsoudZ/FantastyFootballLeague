class FantasyTeamsController < ApplicationController
  before_action :authenticate_user!
  before_action :set_league

  def create
    authorize @league, :manage?

    @team = @league.fantasy_teams.build(team_params)
    @team.user ||= current_user

    if @team.save
      redirect_to league_path(@league), notice: "Team added."
    else
      redirect_to league_path(@league), alert: @team.errors.full_messages.to_sentence
    end
  end

  private

  def set_league
    @league = League.find(params[:league_id])
  end

  def team_params
    params.require(:fantasy_team).permit(:name, :manager_name, :user_id)
  end
end
