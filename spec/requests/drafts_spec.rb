require "rails_helper"

RSpec.describe "Drafts", type: :request do
  fixtures :all

  let(:league) { leagues(:one) }
  let(:commissioner) { users(:one) }
  let(:member) { users(:two) }

  describe "POST /leagues/:league_id/draft/start" do
    it "allows commissioners to start a draft" do
      sign_in commissioner
      league.update!(draft_type: :snake, draft_rounds: 1, draft_randomize_order: false)

      expect do
        post start_league_draft_path(league)
      end.to change(Draft, :count).by(1)

      expect(response).to redirect_to(league_path(league))
      expect(Draft.order(:created_at).last).to be_status_active
    end

    it "denies members from starting a draft" do
      sign_in member

      expect do
        post start_league_draft_path(league)
      end.not_to change(Draft, :count)

      expect(response).to redirect_to(leagues_path)
    end
  end

  describe "POST /leagues/:league_id/draft/make_pick" do
    let(:player) { Player.create!(full_name: "Request Draft RB", nfl_team: "TEN", position: "RB", active: true) }
    let(:draft) do
      league.update!(draft_type: :snake, draft_rounds: 1, draft_randomize_order: false)
      Drafts::Start.new(league:, started_by: commissioner).call.draft
    end

    it "allows commissioner to submit a valid pick" do
      sign_in commissioner

      expect do
        post make_pick_league_draft_path(league), params: {
          draft_pick: {
            fantasy_team_id: draft.on_clock_fantasy_team.id,
            player_id: player.id
          }
        }
      end.to change(DraftPick, :count).by(1)

      expect(response).to redirect_to(league_path(league))
    end

    it "denies members from picking for another manager's team" do
      sign_in member

      expect do
        post make_pick_league_draft_path(league), params: {
          draft_pick: {
            fantasy_team_id: draft.on_clock_fantasy_team.id,
            player_id: player.id
          }
        }
      end.not_to change(DraftPick, :count)

      expect(response).to redirect_to(leagues_path)
    end
  end

  describe "POST /leagues/:league_id/draft/queue_player" do
    let(:draft) do
      league.update!(draft_type: :snake, draft_rounds: 1, draft_randomize_order: false)
      Drafts::Start.new(league:, started_by: commissioner).call.draft
    end
    let(:queue_player) { Player.create!(full_name: "Queue RB", nfl_team: "SF", position: "RB", active: true) }

    it "allows commissioners to queue a player for any team in the draft" do
      sign_in commissioner

      expect do
        post queue_player_league_draft_path(league), params: {
          auto_pick_queue_entry: {
            fantasy_team_id: draft.on_clock_fantasy_team.id,
            player_id: queue_player.id
          }
        }
      end.to change(AutoPickQueueEntry, :count).by(1)

      expect(response).to redirect_to(league_path(league))
    end

    it "denies members from queueing for another manager's team" do
      sign_in member
      draft

      expect do
        post queue_player_league_draft_path(league), params: {
          auto_pick_queue_entry: {
            fantasy_team_id: fantasy_teams(:one).id,
            player_id: queue_player.id
          }
        }
      end.not_to change(AutoPickQueueEntry, :count)

      expect(response).to redirect_to(leagues_path)
    end
  end

  describe "POST /leagues/:league_id/draft/remove_queued_player" do
    let(:draft) do
      league.update!(draft_type: :snake, draft_rounds: 1, draft_randomize_order: false)
      Drafts::Start.new(league:, started_by: commissioner).call.draft
    end
    let!(:queue_entry) do
      queue_player = Player.create!(full_name: "Queue Remove WR", nfl_team: "GB", position: "WR", active: true)
      draft.auto_pick_queue_entries.create!(fantasy_team: fantasy_teams(:one), player: queue_player)
    end

    it "allows commissioners to remove a queue entry" do
      sign_in commissioner

      expect do
        post remove_queued_player_league_draft_path(league), params: {
          auto_pick_queue_entry: {
            id: queue_entry.id
          }
        }
      end.to change(AutoPickQueueEntry, :count).by(-1)

      expect(response).to redirect_to(league_path(league))
    end

    it "denies members from removing another manager's queue entry" do
      sign_in member

      expect do
        post remove_queued_player_league_draft_path(league), params: {
          auto_pick_queue_entry: {
            id: queue_entry.id
          }
        }
      end.not_to change(AutoPickQueueEntry, :count)

      expect(response).to redirect_to(leagues_path)
    end
  end

  describe "POST /leagues/:league_id/draft/reorder_queued_player" do
    let(:draft) do
      league.update!(draft_type: :snake, draft_rounds: 1, draft_randomize_order: false)
      Drafts::Start.new(league:, started_by: commissioner).call.draft
    end

    it "allows commissioners to reorder queue entries with ordered ids" do
      sign_in commissioner
      team = fantasy_teams(:one)
      first_player = Player.create!(full_name: "Request Queue 1", nfl_team: "NYJ", position: "RB", active: true)
      second_player = Player.create!(full_name: "Request Queue 2", nfl_team: "NE", position: "WR", active: true)
      first_entry = draft.auto_pick_queue_entries.create!(fantasy_team: team, player: first_player)
      second_entry = draft.auto_pick_queue_entries.create!(fantasy_team: team, player: second_player)

      post reorder_queued_player_league_draft_path(league), params: {
        auto_pick_queue_entry: {
          fantasy_team_id: team.id,
          ordered_entry_ids: [ second_entry.id, first_entry.id ]
        }
      }

      expect(response).to redirect_to(league_path(league))
      expect(first_entry.reload.queue_position).to eq(2)
      expect(second_entry.reload.queue_position).to eq(1)
    end

    it "denies members from reordering another manager's queue entries" do
      sign_in member
      team = fantasy_teams(:one)
      first_player = Player.create!(full_name: "Request Queue Denied 1", nfl_team: "BUF", position: "RB", active: true)
      second_player = Player.create!(full_name: "Request Queue Denied 2", nfl_team: "MIA", position: "WR", active: true)
      first_entry = draft.auto_pick_queue_entries.create!(fantasy_team: team, player: first_player)
      second_entry = draft.auto_pick_queue_entries.create!(fantasy_team: team, player: second_player)

      post reorder_queued_player_league_draft_path(league), params: {
        auto_pick_queue_entry: {
          fantasy_team_id: team.id,
          ordered_entry_ids: [ second_entry.id, first_entry.id ]
        }
      }

      expect(response).to redirect_to(leagues_path)
    end
  end

  describe "POST /leagues/:league_id/draft/place_bid" do
    let(:draft) do
      league.update!(draft_type: :auction, draft_rounds: 1, draft_randomize_order: false, auction_budget: 200)
      Drafts::Start.new(league:, started_by: commissioner).call.draft
    end
    let(:nomination) do
      auction_player = Player.create!(full_name: "Request Auction TE", nfl_team: "LAR", position: "TE", active: true)
      Drafts::StartNomination.new(
        draft: draft,
        nominating_team: draft.next_nominating_fantasy_team,
        player: auction_player
      ).call.nomination
    end

    it "allows members to place bids for their own teams" do
      sign_in member

      expect do
        post place_bid_league_draft_path(league), params: {
          auction_bid: {
            nomination_id: nomination.id,
            fantasy_team_id: fantasy_teams(:three).id,
            bid_amount: 12
          }
        }
      end.to change(AuctionBid, :count).by(1)

      expect(response).to redirect_to(league_path(league))
    end

    it "denies bidding for another user's team" do
      sign_in member

      expect do
        post place_bid_league_draft_path(league), params: {
          auction_bid: {
            nomination_id: nomination.id,
            fantasy_team_id: fantasy_teams(:one).id,
            bid_amount: 12
          }
        }
      end.not_to change(AuctionBid, :count)

      expect(response).to redirect_to(leagues_path)
    end
  end
end
