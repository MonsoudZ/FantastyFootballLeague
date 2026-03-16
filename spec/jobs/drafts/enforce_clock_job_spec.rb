require "rails_helper"

RSpec.describe Drafts::EnforceClockJob do
  fixtures :all

  describe "#perform" do
    let(:league) { leagues(:one) }
    let(:commissioner) { users(:one) }

    it "auto-picks when a snake draft pick clock expires" do
      league.update!(draft_type: :snake, draft_rounds: 1, draft_randomize_order: false)
      draft = Drafts::Start.new(league:, started_by: commissioner).call.draft
      Player.create!(full_name: "Clock Expire RB", nfl_team: "BUF", position: "RB", active: true)

      deadline = 2.minutes.ago.change(usec: 0)
      draft.update!(active_pick_deadline_at: deadline)

      expect do
        described_class.perform_now(draft_id: draft.id, expected_deadline_at: deadline.iso8601)
      end.to change(DraftPick, :count).by(1)
    end

    it "auto-closes nominations when the auction clock expires" do
      draft = start_auction_draft!
      nomination = create_bidded_nomination!(draft)
      deadline = expire_nomination_clock!(draft)

      expect do
        described_class.perform_now(draft_id: draft.id, expected_deadline_at: deadline.iso8601)
      end.to change(DraftPick, :count).by(1)

      expect(nomination.reload).to be_status_closed
      expect(nomination.winning_fantasy_team).to eq(fantasy_teams(:three))
    end

    def start_auction_draft!
      league.update!(draft_type: :auction, draft_rounds: 1, draft_randomize_order: false, auction_budget: 200)
      Drafts::Start.new(league:, started_by: commissioner).call.draft
    end

    def create_bidded_nomination!(draft)
      player = Player.create!(full_name: "Clock Expire WR", nfl_team: "NYG", position: "WR", active: true)
      nomination = Drafts::StartNomination.new(
        draft: draft,
        nominating_team: draft.next_nominating_fantasy_team,
        player: player
      ).call.nomination
      Drafts::PlaceBid.new(
        nomination: nomination,
        fantasy_team: fantasy_teams(:three),
        bid_amount: 15,
        placed_by: users(:two)
      ).call
      nomination
    end

    def expire_nomination_clock!(draft)
      deadline = 2.minutes.ago.change(usec: 0)
      draft.update!(active_nomination_deadline_at: deadline)
      deadline
    end
  end
end
