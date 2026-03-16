require "rails_helper"

RSpec.describe Drafts::CloseNomination do
  fixtures :all

  let(:league) { leagues(:one) }
  let(:commissioner) { users(:one) }
  let(:member) { users(:two) }
  let(:draft) do
    league.update!(draft_type: :auction, draft_rounds: 1, draft_randomize_order: false, auction_budget: 200)
    Drafts::Start.new(league:, started_by: commissioner).call.draft
  end
  let(:nomination) do
    auction_player = Player.create!(full_name: "Auction WR", nfl_team: "DET", position: "WR", active: true)
    Drafts::StartNomination.new(
      draft: draft,
      nominating_team: draft.next_nominating_fantasy_team,
      player: auction_player
    ).call.nomination
  end

  before do
    Drafts::PlaceBid.new(
      nomination: nomination,
      fantasy_team: fantasy_teams(:three),
      bid_amount: 23,
      placed_by: member
    ).call
  end

  it "awards the player to the highest bidder and records an auction pick" do
    result = described_class.new(nomination: nomination, closed_by: commissioner).call

    expect(result).to be_success
    expect(nomination.reload).to be_status_closed
    expect(nomination.winning_fantasy_team).to eq(fantasy_teams(:three))
    expect(nomination.winning_bid).to eq(23)
    expect(result.pick).to be_acquisition_mode_auction_win
    expect(result.pick.fantasy_team).to eq(fantasy_teams(:three))
    expect(draft.reload.remaining_budget_for(fantasy_teams(:three))).to eq(177)
    expect(draft.active_nomination_deadline_at).to be_nil
  end
end
