require "rails_helper"

RSpec.describe "RosterSpots", type: :request do
  fixtures :all

  let(:league) { leagues(:one) }
  let(:commissioner) { users(:one) }
  let(:available_player) do
    Player.create!(full_name: "CeeDee Lamb", nfl_team: "DAL", position: "WR", active: true)
  end
  let(:roster_spot) { roster_spots(:one) }

  describe "POST /leagues/:league_id/roster_spots" do
    it "allows commissioner to add a player to a roster" do
      sign_in commissioner

      expect do
        expect do
          post league_roster_spots_path(league), params: {
            roster_spot: {
              fantasy_team_id: fantasy_teams(:one).id,
              player_id: available_player.id
            }
          }
        end.to change(LeagueTransaction, :count).by(1)
      end.to change(RosterSpot, :count).by(1)

      created_spot = RosterSpot.order(:created_at).last
      expect(created_spot).to be_slot_wr
      expect(response).to redirect_to(league_path(league))
    end

    it "denies user without commissioner access" do
      sign_in users(:two)

      expect do
        post league_roster_spots_path(league), params: {
          roster_spot: {
            fantasy_team_id: fantasy_teams(:one).id,
            player_id: available_player.id
          }
        }
      end.not_to change(RosterSpot, :count)

      expect(response).to redirect_to(leagues_path)
    end

    it "blocks roster add when the round is locked" do
      league.update!(lineup_lock: "full_round_lock", period_lock_at: 1.hour.ago)
      sign_in commissioner

      expect do
        post league_roster_spots_path(league), params: {
          roster_spot: {
            fantasy_team_id: fantasy_teams(:one).id,
            player_id: available_player.id
          }
        }
      end.not_to change(RosterSpot, :count)

      expect(response).to redirect_to(league_path(league))
    end
  end

  describe "DELETE /leagues/:league_id/roster_spots/:id" do
    it "allows commissioner to drop a player from a roster" do
      sign_in commissioner

      expect do
        expect do
          delete league_roster_spot_path(league, roster_spot)
        end.to change(LeagueTransaction, :count).by(1)
      end.to change(RosterSpot, :count).by(-1)

      expect(response).to redirect_to(league_path(league))
    end

    it "blocks commissioner drop when the player kickoff has passed" do
      sign_in commissioner
      roster_spot.player.update!(kickoff_at: 1.hour.ago)

      expect do
        delete league_roster_spot_path(league, roster_spot)
      end.not_to change(RosterSpot, :count)

      expect(response).to redirect_to(league_path(league))
    end
  end

  describe "PATCH /leagues/:league_id/roster_spots/:id" do
    it "allows commissioner to move a player to another lineup slot" do
      sign_in commissioner

      patch league_roster_spot_path(league, roster_spot), params: {
        roster_spot: { slot: :bench }
      }

      expect(response).to redirect_to(league_path(league))
      expect(roster_spot.reload).to be_slot_bench
    end

    it "allows team owner to move their own player's slot" do
      sign_in users(:two)

      patch league_roster_spot_path(league, roster_spots(:two)), params: {
        roster_spot: { slot: :flex }
      }

      expect(response).to redirect_to(league_path(league))
      expect(roster_spots(:two).reload).to be_slot_flex
    end

    it "denies user without commissioner access" do
      sign_in users(:two)

      patch league_roster_spot_path(league, roster_spot), params: {
        roster_spot: { slot: :bench }
      }

      expect(response).to redirect_to(leagues_path)
      expect(roster_spot.reload).to be_slot_qb
    end

    it "blocks slot changes when player kickoff has passed" do
      sign_in commissioner
      roster_spot.player.update!(kickoff_at: 1.hour.ago)

      patch league_roster_spot_path(league, roster_spot), params: {
        roster_spot: { slot: :bench }
      }

      expect(response).to redirect_to(league_path(league))
      expect(roster_spot.reload).to be_slot_qb
    end
  end
end
