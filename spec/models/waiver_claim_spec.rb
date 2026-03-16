require "rails_helper"

RSpec.describe WaiverClaim, type: :model do
  fixtures :all

  it "uses team priority in priority leagues and allows blank claim priority" do
    available_player = Player.create!(full_name: "Jayden Daniels", nfl_team: "WAS", position: "QB", active: true)

    claim = described_class.new(
      league: leagues(:one),
      fantasy_team: fantasy_teams(:one),
      player: available_player,
      submitted_by: users(:one),
      window_closes_at: 1.hour.from_now
    )

    expect(claim).to be_valid
  end

  it "requires bid amount in FAAB leagues" do
    claim = described_class.new(
      league: leagues(:two),
      fantasy_team: fantasy_teams(:two),
      player: players(:three),
      submitted_by: users(:two),
      window_closes_at: 1.hour.from_now
    )

    expect(claim).not_to be_valid
    expect(claim.errors[:bid_amount]).to include("is required for FAAB waivers")
  end

  it "rejects claims for rostered players" do
    claim = described_class.new(
      league: leagues(:one),
      fantasy_team: fantasy_teams(:one),
      player: players(:one),
      submitted_by: users(:one),
      priority_rank: 1,
      window_closes_at: 1.hour.from_now
    )

    expect(claim).not_to be_valid
    expect(claim.errors[:player]).to include("is already rostered in this league")
  end

  it "rejects bids above team FAAB balance" do
    league = leagues(:two)
    team = fantasy_teams(:two)
    team.update!(faab_balance: 15)

    claim = described_class.new(
      league: league,
      fantasy_team: team,
      player: players(:three),
      submitted_by: users(:two),
      bid_amount: 20,
      window_closes_at: 1.hour.from_now
    )

    expect(claim).not_to be_valid
    expect(claim.errors[:bid_amount]).to include("cannot exceed team FAAB balance")
  end
end
