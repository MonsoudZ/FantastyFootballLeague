require "rails_helper"

RSpec.describe Waivers::ProcessPendingClaims do
  fixtures :all

  describe "#call" do
    let(:league) { leagues(:one) }
    let(:processor) { users(:one) }

    it "awards player to highest priority claim and closes competing claims" do
      original_priority = fantasy_teams(:one).waiver_priority_position

      result = described_class.new(league:, processed_by: processor).call

      expect(result).to be_success
      expect(waiver_claims(:one).reload).to be_status_won
      expect(waiver_claims(:two).reload).to be_status_lost
      expect(waiver_claims(:three).reload).to be_status_pending
      awarded_spot = RosterSpot.find_by!(league: league, fantasy_team: fantasy_teams(:one), player: players(:two))
      expect(awarded_spot).to be_slot_rb
      expect(LeagueTransaction.where(league:, player: players(:two)).count).to eq(1)
      expect(fantasy_teams(:one).reload.waiver_priority_position).to be > original_priority
    end

    it "uses highest bid in FAAB leagues" do
      league = leagues(:two)
      team_two = fantasy_teams(:two)
      team_three = league.fantasy_teams.create!(name: "Seattle Storm", manager_name: "Skye", user: users(:one))

      low_bid_claim = create_faab_claim(league:, team: team_two, user: users(:two), bid_amount: 10)
      high_bid_claim = create_faab_claim(league:, team: team_three, user: users(:one), bid_amount: 25)

      result = described_class.new(league:, processed_by: users(:two)).call

      expect(result).to be_success
      expect(low_bid_claim.reload).to be_status_lost
      expect(high_bid_claim.reload).to be_status_won
      awarded_spot = RosterSpot.find_by!(league:, fantasy_team: team_three, player: players(:one))
      expect(awarded_spot).to be_slot_qb
      expect(team_three.reload.faab_balance).to eq(75)
    end

    it "does not process claims when full-round lock is active" do
      league.update!(lineup_lock: "full_round_lock", period_lock_at: 1.hour.ago)

      result = described_class.new(league:, processed_by: processor).call

      expect(result).not_to be_success
      expect(waiver_claims(:one).reload).to be_status_pending
      expect(waiver_claims(:two).reload).to be_status_pending
    end

    def create_faab_claim(league:, team:, user:, bid_amount:)
      league.waiver_claims.create!(
        fantasy_team: team,
        player: players(:one),
        submitted_by: user,
        bid_amount: bid_amount,
        window_closes_at: 2.hours.ago
      )
    end
  end
end
