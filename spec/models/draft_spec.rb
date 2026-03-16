require "rails_helper"

RSpec.describe Draft, type: :model do
  fixtures :all

  let(:league) { leagues(:one) }

  describe "snake clock logic" do
    it "supports third-round reversal ordering" do
      draft = build_draft!(draft_type: :snake, third_round_reversal: true, rounds_count: 4)
      create_slots!(draft)
      expected_on_clock_slots = [ 1, 2, 2, 1, 2 ]

      expected_on_clock_slots.each_with_index do |slot_number, index|
        expect(draft.on_clock_slot_number).to eq(slot_number)
        break if index == expected_on_clock_slots.length - 1

        make_pick_for_slot!(draft:, slot_number:, sequence: index + 1)
      end
    end
  end

  describe "#remaining_budget_for" do
    it "subtracts closed winning bids from the draft budget" do
      draft = build_draft!(draft_type: :auction, rounds_count: 1, auction_budget: 200)
      create_slots!(draft)
      nomination = create_closed_nomination!(draft:, winner: fantasy_teams(:three), winning_bid: 27)
      nomination.auction_bids.create!(fantasy_team: fantasy_teams(:three), placed_by: users(:two), bid_amount: 27)

      expect(draft.remaining_budget_for(fantasy_teams(:three))).to eq(173)
    end
  end

  private

  def build_draft!(draft_type:, rounds_count:, auction_budget: 200, third_round_reversal: false)
    described_class.create!(
      league: league,
      started_by: users(:one),
      status: :active,
      draft_type: draft_type,
      rounds_count: rounds_count,
      pick_seconds: 90,
      auction_budget: auction_budget,
      randomize_order: false,
      third_round_reversal: third_round_reversal,
      started_at: Time.current
    )
  end

  def create_slots!(draft)
    draft.draft_slots.create!(fantasy_team: fantasy_teams(:one), slot_number: 1)
    draft.draft_slots.create!(fantasy_team: fantasy_teams(:three), slot_number: 2)
  end

  def make_pick_for_slot!(draft:, slot_number:, sequence:)
    slot = draft.draft_slots.find_by!(slot_number: slot_number)
    draft.draft_picks.create!(
      fantasy_team: slot.fantasy_team,
      player: Player.create!(full_name: "Clock Player #{sequence}", nfl_team: "T#{sequence}", position: "RB", active: true),
      made_by: slot.fantasy_team.user,
      pick_number: sequence,
      round_number: draft.current_round_number,
      slot_number: slot_number
    )
  end

  def create_closed_nomination!(draft:, winner:, winning_bid:)
    draft.auction_nominations.create!(
      player: Player.create!(full_name: "Budget Player", nfl_team: "BUD", position: "TE", active: true),
      nominated_by_team: fantasy_teams(:one),
      nomination_number: 1,
      status: :closed,
      opened_at: Time.current,
      closed_at: Time.current,
      winning_fantasy_team: winner,
      winning_bid: winning_bid
    )
  end
end
