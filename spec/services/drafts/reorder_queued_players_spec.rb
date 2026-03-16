require "rails_helper"

RSpec.describe Drafts::ReorderQueuedPlayers do
  fixtures :all

  describe "#call" do
    let(:league) { leagues(:one) }
    let(:commissioner) { users(:one) }
    let(:draft) do
      league.update!(draft_type: :snake, draft_rounds: 1, draft_randomize_order: false)
      Drafts::Start.new(league:, started_by: commissioner).call.draft
    end

    it "reorders queue priorities using a full ordered id list" do
      team = draft.on_clock_fantasy_team
      first_player = Player.create!(full_name: "Sort One", nfl_team: "NO", position: "RB", active: true)
      second_player = Player.create!(full_name: "Sort Two", nfl_team: "SEA", position: "WR", active: true)
      third_player = Player.create!(full_name: "Sort Three", nfl_team: "ATL", position: "TE", active: true)
      first_entry = draft.auto_pick_queue_entries.create!(fantasy_team: team, player: first_player)
      second_entry = draft.auto_pick_queue_entries.create!(fantasy_team: team, player: second_player)
      third_entry = draft.auto_pick_queue_entries.create!(fantasy_team: team, player: third_player)

      result = described_class.new(
        draft: draft,
        fantasy_team: team,
        ordered_entry_ids: [ third_entry.id, first_entry.id, second_entry.id ]
      ).call

      expect(result).to be_success
      expect(third_entry.reload.queue_position).to eq(1)
      expect(first_entry.reload.queue_position).to eq(2)
      expect(second_entry.reload.queue_position).to eq(3)
    end

    it "fails when ordered ids do not match the team queue" do
      team = draft.on_clock_fantasy_team
      first_player = Player.create!(full_name: "Sort Invalid 1", nfl_team: "NYJ", position: "RB", active: true)
      second_player = Player.create!(full_name: "Sort Invalid 2", nfl_team: "NE", position: "WR", active: true)
      first_entry = draft.auto_pick_queue_entries.create!(fantasy_team: team, player: first_player)
      draft.auto_pick_queue_entries.create!(fantasy_team: team, player: second_player)

      result = described_class.new(
        draft: draft,
        fantasy_team: team,
        ordered_entry_ids: [ first_entry.id ]
      ).call

      expect(result).not_to be_success
      expect(result.message).to include("Queue order was invalid")
    end
  end
end
