class LeagueInvitesController < ApplicationController
  before_action :authenticate_user!, except: :show
  before_action :set_league, only: [ :create, :destroy ]
  before_action :set_invite_by_token, only: [ :show, :accept ]
  before_action :set_league_invite, only: :destroy

  def show
    authorize @league_invite
  end

  def create
    authorize @league, :manage?

    invite_email = invite_params[:email].to_s.strip.downcase
    if @league.user_with_email_in_league?(invite_email)
      return redirect_to league_path(@league), alert: "#{invite_email} is already in this league."
    end

    @league_invite = @league.league_invites.new(email: invite_email, inviter: current_user)
    if @league_invite.save
      link = league_invite_url(@league_invite)
      redirect_to league_path(@league), notice: "Invite created for #{invite_email}. Share this link: #{link}"
    else
      redirect_to league_path(@league), alert: @league_invite.errors.full_messages.to_sentence
    end
  end

  def destroy
    authorize @league, :manage?

    if @league_invite.status_pending?
      @league_invite.update!(status: :revoked)
      redirect_to league_path(@league), notice: "Invite revoked."
    else
      redirect_to league_path(@league), alert: "Only pending invites can be revoked."
    end
  end

  def accept
    authorize @league_invite, :accept?

    @league_invite.accept!(current_user)
    redirect_to league_path(@league_invite.league), notice: "You have joined #{@league_invite.league.name}."
  rescue ArgumentError => error
    redirect_to league_invite_path(@league_invite), alert: error.message
  rescue ActiveRecord::RecordInvalid => error
    redirect_to league_invite_path(@league_invite), alert: error.record.errors.full_messages.to_sentence
  end

  private

  def set_league
    @league = League.find(params[:league_id])
  end

  def set_invite_by_token
    @league_invite = LeagueInvite.find_by!(token: params[:token])
  end

  def set_league_invite
    @league_invite = @league.league_invites.find(params[:id])
  end

  def invite_params
    params.require(:league_invite).permit(:email)
  end
end
