require "rails_helper"

RSpec.describe Drafts::AutoPick do
  fixtures :all

  describe "#call" do
    let(:league) { leagues(:one) }
    let(:commissioner) { users(:one) }
    let(:draft) do
      league.update!(draft_type: :snake, draft_rounds: 1, draft_randomize_order: false)
      Drafts::Start.new(league:, started_by: commissioner).call.draft
    end

    it "selects an eligible player for the on-clock team" do
      Player.create!(full_name: "Auto Pick RB", nfl_team: "ATL", position: "RB", active: true)

      result = nil
      expect do
        result = described_class.new(draft: draft).call
      end.to change(DraftPick, :count).by(1)

      expect(result).to be_success
      expect(result.pick).to be_acquisition_mode_draft_pick
    end

    it "uses queued players before fallback priority" do
      on_clock_team = draft.on_clock_fantasy_team
      queued_player = Player.create!(full_name: "Queue First", nfl_team: "DAL", position: "WR", active: true)
      fallback_player = Player.create!(full_name: "Fallback RB", nfl_team: "ATL", position: "RB", active: true)
      draft.auto_pick_queue_entries.create!(fantasy_team: on_clock_team, player: queued_player)

      result = described_class.new(draft: draft).call

      expect(result).to be_success
      expect(result.pick.player).to eq(queued_player)
      expect(AutoPickQueueEntry.where(draft: draft, player: queued_player)).to be_empty
      expect(AutoPickQueueEntry.where(draft: draft, player: fallback_player)).to be_empty
    end

    it "fails when no player can fit an open slot" do
      RosterSpot::SLOT_CAPS.each do |slot_name, cap|
        existing_count = fantasy_teams(:one).roster_spots.where(slot: RosterSpot.slots.fetch(slot_name.to_s)).count
        (cap - existing_count).times do |index|
          player = Player.create!(
            full_name: "#{slot_name.upcase} Lock #{index}",
            nfl_team: "CAP",
            position: RosterSpot::SLOT_POSITIONS.fetch(slot_name).first,
            active: true
          )
          fantasy_teams(:one).roster_spots.create!(league: league, player: player, added_by: commissioner, slot: slot_name)
        end
      end

      result = described_class.new(draft: draft).call

      expect(result).not_to be_success
      expect(result.message).to include("No eligible players")
    end
  end
end
