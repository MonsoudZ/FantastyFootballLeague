require "rails_helper"

RSpec.describe "LeagueInvites", type: :request do
  fixtures :all

  let(:league) { leagues(:one) }
  let(:commissioner) { users(:one) }
  let(:member) { users(:two) }
  let(:invite) { league_invites(:pending_for_member) }

  describe "POST /leagues/:league_id/league_invites" do
    it "allows commissioner to create an invite" do
      sign_in commissioner

      expect do
        post league_league_invites_path(league), params: {
          league_invite: { email: "newmember@example.com" }
        }
      end.to change(LeagueInvite, :count).by(1)

      expect(response).to redirect_to(league_path(league))
    end

    it "denies member from creating an invite" do
      sign_in member

      expect do
        post league_league_invites_path(league), params: {
          league_invite: { email: "blocked@example.com" }
        }
      end.not_to change(LeagueInvite, :count)

      expect(response).to redirect_to(leagues_path)
    end
  end

  describe "GET /league_invites/:token" do
    it "is public" do
      get league_invite_path(invite)
      expect(response).to have_http_status(:ok)
    end
  end

  describe "POST /league_invites/:token/accept" do
    it "lets invited user accept and join league" do
      sign_in member

      post accept_league_invite_path(invite)

      expect(response).to redirect_to(league_path(league))
      expect(league.reload.member?(member)).to be(true)
      expect(invite.reload.status).to eq("accepted")
    end
  end
end
