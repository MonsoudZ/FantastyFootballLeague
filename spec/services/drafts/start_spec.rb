require "rails_helper"

RSpec.describe Drafts::Start do
  fixtures :all

  describe "#call" do
    let(:league) { leagues(:one) }
    let(:commissioner) { users(:one) }

    it "creates an active draft with ordered slots" do
      league.update!(draft_type: :snake, draft_rounds: 2, draft_randomize_order: false)

      result = described_class.new(league:, started_by: commissioner).call

      expect(result).to be_success
      expect(result.draft).to be_status_active
      expect(result.draft.draft_slots.order(:slot_number).map(&:fantasy_team_id)).to eq(
        [ fantasy_teams(:one).id, fantasy_teams(:three).id ]
      )
      expect(result.draft.on_clock_fantasy_team).to eq(fantasy_teams(:one))
      expect(result.draft.active_pick_deadline_at).to be_present
    end

    it "rejects duplicate active drafts" do
      league.update!(draft_randomize_order: false)
      described_class.new(league:, started_by: commissioner).call

      result = described_class.new(league:, started_by: commissioner).call

      expect(result).not_to be_success
      expect(result.message).to eq("An active draft already exists for this league.")
    end
  end
end
