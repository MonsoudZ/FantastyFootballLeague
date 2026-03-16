require "rails_helper"

RSpec.describe "WaiverClaims", type: :request do
  fixtures :all

  let(:league) { leagues(:one) }
  let(:member) { users(:two) }
  let(:commissioner) { users(:one) }
  let(:available_player) do
    Player.create!(full_name: "Amon-Ra St. Brown", nfl_team: "DET", position: "WR", active: true)
  end
  let(:outsider) do
    User.create!(
      email: "outsider@example.com",
      password: "password123",
      password_confirmation: "password123"
    )
  end

  describe "POST /leagues/:league_id/waiver_claims" do
    it "allows a league member to submit a claim for their own team" do
      sign_in member

      expect do
        post league_waiver_claims_path(league), params: {
          waiver_claim: {
            fantasy_team_id: fantasy_teams(:three).id,
            player_id: available_player.id
          }
        }
      end.to change(WaiverClaim, :count).by(1)

      created_claim = WaiverClaim.order(:created_at).last
      expect(created_claim.submitted_by).to eq(member)
      expect(created_claim.window_closes_at).to be_within(3.seconds).of(24.hours.from_now)
      expect(response).to redirect_to(league_path(league))
    end

    it "denies claiming for another member's team" do
      sign_in member

      expect do
        post league_waiver_claims_path(league), params: {
          waiver_claim: {
            fantasy_team_id: fantasy_teams(:one).id,
            player_id: available_player.id
          }
        }
      end.not_to change(WaiverClaim, :count)

      expect(response).to redirect_to(leagues_path)
    end

    it "denies users outside the league" do
      sign_in outsider

      expect do
        post league_waiver_claims_path(league), params: {
          waiver_claim: {
            fantasy_team_id: fantasy_teams(:three).id,
            player_id: available_player.id
          }
        }
      end.not_to change(WaiverClaim, :count)

      expect(response).to redirect_to(leagues_path)
    end
  end

  describe "DELETE /leagues/:league_id/waiver_claims/:id" do
    it "allows submitter to cancel pending claim" do
      sign_in member

      delete league_waiver_claim_path(league, waiver_claims(:three))

      expect(response).to redirect_to(league_path(league))
      expect(waiver_claims(:three).reload).to be_status_canceled
    end

    it "denies users outside the league" do
      sign_in outsider

      delete league_waiver_claim_path(league, waiver_claims(:three))

      expect(response).to redirect_to(leagues_path)
      expect(waiver_claims(:three).reload).to be_status_pending
    end
  end

  describe "POST /leagues/:league_id/waiver_claims/process_pending" do
    it "allows commissioner to process ready claims" do
      sign_in commissioner

      post process_pending_league_waiver_claims_path(league)

      expect(response).to redirect_to(league_path(league))
      expect(waiver_claims(:one).reload).to be_status_won
      expect(waiver_claims(:two).reload).to be_status_lost
    end

    it "denies members from processing claims" do
      sign_in member

      post process_pending_league_waiver_claims_path(league)

      expect(response).to redirect_to(leagues_path)
      expect(waiver_claims(:one).reload).to be_status_pending
      expect(waiver_claims(:two).reload).to be_status_pending
    end
  end
end
