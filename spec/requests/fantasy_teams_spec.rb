require "rails_helper"

RSpec.describe "FantasyTeams", type: :request do
  fixtures :all

  let(:league) { leagues(:one) }

  before do
    sign_in users(:one)
  end

  describe "POST /leagues/:league_id/fantasy_teams" do
    it "creates a fantasy team" do
      expect do
        post league_fantasy_teams_path(league), params: {
          fantasy_team: {
            name: "Miami Meteors",
            manager_name: "Taylor"
          }
        }
      end.to change(FantasyTeam, :count).by(1)

      expect(response).to redirect_to(league_path(league))
    end
  end
end
