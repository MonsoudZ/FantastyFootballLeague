require "rails_helper"

RSpec.describe AutoPickQueueEntry, type: :model do
  fixtures :all

  let(:league) { leagues(:one) }
  let(:commissioner) { users(:one) }
  let(:draft) do
    league.update!(draft_type: :snake, draft_rounds: 1, draft_randomize_order: false)
    Drafts::Start.new(league:, started_by: commissioner).call.draft
  end

  it "re-sequences queue positions when an item is removed" do
    team = draft.on_clock_fantasy_team
    first_player = Player.create!(full_name: "Queue Model 1", nfl_team: "NO", position: "RB", active: true)
    second_player = Player.create!(full_name: "Queue Model 2", nfl_team: "NE", position: "WR", active: true)

    first_entry = described_class.create!(draft:, fantasy_team: team, player: first_player)
    second_entry = described_class.create!(draft:, fantasy_team: team, player: second_player)

    first_entry.destroy!

    expect(second_entry.reload.queue_position).to eq(1)
  end

  it "requires queued teams to be part of the current draft" do
    outsider_team = fantasy_teams(:two)
    player = Player.create!(full_name: "Outsider Queue", nfl_team: "PIT", position: "RB", active: true)

    entry = described_class.new(draft:, fantasy_team: outsider_team, player: player)

    expect(entry).not_to be_valid
    expect(entry.errors[:fantasy_team]).to include("must be part of the current draft")
  end
end
