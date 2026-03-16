class WaiverClaimsController < ApplicationController
  before_action :authenticate_user!
  before_action :set_league
  before_action :set_waiver_claim, only: :destroy

  def create
    @waiver_claim = @league.waiver_claims.new(waiver_claim_params)
    @waiver_claim.submitted_by = current_user
    @waiver_claim.window_closes_at = Time.current + @league.waiver_window_hours.hours
    @waiver_claim.priority_rank = nil
    @waiver_claim.bid_amount = nil if @league.waiver_claim_mode_priority?

    authorize @waiver_claim

    if @waiver_claim.save
      redirect_to league_path(@league), notice: "Waiver claim submitted."
    else
      redirect_to league_path(@league), alert: @waiver_claim.errors.full_messages.to_sentence
    end
  end

  def destroy
    authorize @waiver_claim

    @waiver_claim.update!(status: :canceled, processed_at: Time.current)
    redirect_to league_path(@league), notice: "Waiver claim canceled."
  rescue ActiveRecord::RecordInvalid => error
    redirect_to league_path(@league), alert: error.record.errors.full_messages.to_sentence
  end

  def process_pending
    authorize @league, :process_waivers?

    result = Waivers::ProcessPendingClaims.new(league: @league, processed_by: current_user).call
    flash_type = result.success? ? :notice : :alert
    redirect_to league_path(@league), flash: { flash_type => result.message }
  end

  private

  def set_league
    @league = League.find(params[:league_id])
  end

  def set_waiver_claim
    @waiver_claim = @league.waiver_claims.find(params[:id])
  end

  def waiver_claim_params
    params.require(:waiver_claim).permit(:fantasy_team_id, :player_id, :bid_amount)
  end
end
