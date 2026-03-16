require "rails_helper"

RSpec.describe Guillotine::AdvancePeriod do
  fixtures :all

  describe "#call" do
    let(:league) { leagues(:one) }
    let(:low_team) { fantasy_teams(:three) }
    let(:commissioner) { users(:one) }

    it "eliminates the lowest scoring team and advances period" do
      extra_player = Player.create!(full_name: "Brock Bowers", nfl_team: "LV", position: "TE", active: true)
      league.roster_spots.create!(fantasy_team: low_team, player: extra_player, added_by: commissioner)
      result = nil

      expect do
        result = described_class.new(league: league, performed_by: commissioner).call
      end.to change { EliminationEvent.where(league: league).count }.by(1)

      expect(result).to be_success
      expect(low_team.reload.eliminated_at).to be_present
      expect(league.reload.current_period_label).to eq("Week 2")
      expect(low_team.roster_spots.count).to eq(0)
      expect(league.league_transactions.where(fantasy_team: low_team, transaction_type: :drop_player).count).to eq(2)
    end

    it "advances period in standard mode without eliminating teams" do
      league.update!(elimination_mode: :standard)

      result = nil
      expect do
        result = described_class.new(league: league, performed_by: commissioner).call
      end.not_to change { EliminationEvent.where(league: league).count }

      expect(result).to be_success
      expect(result.message).to include("standard mode")
      expect(league.reload.current_period_label).to eq("Week 2")
      expect(fantasy_teams(:one).reload.eliminated_at).to be_nil
      expect(fantasy_teams(:three).reload.eliminated_at).to be_nil
    end
  end
end
