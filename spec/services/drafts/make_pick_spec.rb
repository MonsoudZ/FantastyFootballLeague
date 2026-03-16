require "rails_helper"

RSpec.describe Drafts::MakePick do
  fixtures :all

  describe "#call" do
    let(:league) { leagues(:one) }
    let(:commissioner) { users(:one) }
    let(:draft) do
      league.update!(draft_type: :snake, draft_rounds: 1, draft_randomize_order: false)
      Drafts::Start.new(league:, started_by: commissioner).call.draft
    end
    let(:player) { Player.create!(full_name: "Draft RB", nfl_team: "SEA", position: "RB", active: true) }

    it "creates the pick and roster transaction for the on-clock team" do
      on_clock_team = draft.on_clock_fantasy_team
      result = nil

      expect do
        result = described_class.new(
          draft: draft,
          fantasy_team: on_clock_team,
          player: player,
          made_by: commissioner
        ).call
      end.to change(DraftPick, :count).by(1)
        .and change(RosterSpot, :count).by(1)
        .and change(LeagueTransaction, :count).by(1)

      expect(result).to be_success
      expect(DraftPick.order(:created_at).last).to be_acquisition_mode_draft_pick
      expect(draft.reload.active_pick_deadline_at).to be_present
    end

    it "rejects picks from teams not on the clock" do
      off_clock_team = fantasy_teams(:three)

      result = described_class.new(
        draft: draft,
        fantasy_team: off_clock_team,
        player: player,
        made_by: users(:two)
      ).call

      expect(result).not_to be_success
      expect(result.message).to eq("Team is not on the clock.")
    end
  end
end
