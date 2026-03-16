require "rails_helper"

RSpec.describe Drafts::ReorderQueuedPlayer do
  fixtures :all

  describe "#call" do
    let(:league) { leagues(:one) }
    let(:commissioner) { users(:one) }
    let(:draft) do
      league.update!(draft_type: :snake, draft_rounds: 1, draft_randomize_order: false)
      Drafts::Start.new(league:, started_by: commissioner).call.draft
    end

    it "moves an entry up in the queue" do
      team = draft.on_clock_fantasy_team
      first_player = Player.create!(full_name: "Move One", nfl_team: "NO", position: "RB", active: true)
      second_player = Player.create!(full_name: "Move Two", nfl_team: "SEA", position: "WR", active: true)
      first_entry = draft.auto_pick_queue_entries.create!(fantasy_team: team, player: first_player)
      second_entry = draft.auto_pick_queue_entries.create!(fantasy_team: team, player: second_player)

      result = described_class.new(queue_entry: second_entry, direction: "up").call

      expect(result).to be_success
      expect(first_entry.reload.queue_position).to eq(2)
      expect(second_entry.reload.queue_position).to eq(1)
    end

    it "returns a failure when moving the top entry up" do
      team = draft.on_clock_fantasy_team
      top_player = Player.create!(full_name: "Top Entry", nfl_team: "MIA", position: "RB", active: true)
      top_entry = draft.auto_pick_queue_entries.create!(fantasy_team: team, player: top_player)

      result = described_class.new(queue_entry: top_entry, direction: "up").call

      expect(result).not_to be_success
      expect(result.message).to include("already at the top")
    end
  end
end
