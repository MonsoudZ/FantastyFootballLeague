require "rails_helper"

RSpec.describe Drafts::RemoveQueuedPlayer do
  fixtures :all

  describe "#call" do
    let(:league) { leagues(:one) }
    let(:commissioner) { users(:one) }
    let(:draft) do
      league.update!(draft_type: :snake, draft_rounds: 1, draft_randomize_order: false)
      Drafts::Start.new(league:, started_by: commissioner).call.draft
    end

    it "removes the queue entry and resequences remaining priorities" do
      team = draft.on_clock_fantasy_team
      first_player = Player.create!(full_name: "Queue First", nfl_team: "MIN", position: "RB", active: true)
      second_player = Player.create!(full_name: "Queue Second", nfl_team: "DET", position: "WR", active: true)

      first_entry = draft.auto_pick_queue_entries.create!(fantasy_team: team, player: first_player)
      second_entry = draft.auto_pick_queue_entries.create!(fantasy_team: team, player: second_player)

      result = nil
      expect do
        result = described_class.new(queue_entry: first_entry).call
      end.to change(AutoPickQueueEntry, :count).by(-1)

      expect(result).to be_success
      expect(second_entry.reload.queue_position).to eq(1)
    end
  end
end
