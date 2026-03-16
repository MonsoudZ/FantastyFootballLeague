require "rails_helper"

RSpec.describe Drafts::QueuePlayer do
  fixtures :all

  describe "#call" do
    let(:league) { leagues(:one) }
    let(:commissioner) { users(:one) }
    let(:draft) do
      league.update!(draft_type: :snake, draft_rounds: 1, draft_randomize_order: false)
      Drafts::Start.new(league:, started_by: commissioner).call.draft
    end
    let(:team) { draft.on_clock_fantasy_team }
    let(:player) { Player.create!(full_name: "Queued Player", nfl_team: "NYJ", position: "RB", active: true) }

    it "queues a player for the selected team" do
      result = nil

      expect do
        result = described_class.new(draft:, fantasy_team: team, player:).call
      end.to change(AutoPickQueueEntry, :count).by(1)

      expect(result).to be_success
      expect(result.queue_entry.queue_position).to eq(1)
    end

    it "prevents duplicate players in the same team queue" do
      described_class.new(draft:, fantasy_team: team, player:).call

      result = described_class.new(draft:, fantasy_team: team, player:).call

      expect(result).not_to be_success
      expect(result.message).to include("already queued")
    end
  end
end
