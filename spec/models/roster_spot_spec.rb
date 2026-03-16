require "rails_helper"

RSpec.describe RosterSpot, type: :model do
  fixtures :all

  it "requires the fantasy team to belong to the same league" do
    roster_spot = described_class.new(
      league: leagues(:one),
      fantasy_team: fantasy_teams(:two),
      player: players(:two),
      added_by: users(:one)
    )

    expect(roster_spot).not_to be_valid
  end

  it "rejects incompatible lineup slots for a player position" do
    roster_spot = described_class.new(
      league: leagues(:one),
      fantasy_team: fantasy_teams(:one),
      player: players(:one),
      added_by: users(:one),
      slot: :rb
    )

    expect(roster_spot).not_to be_valid
    expect(roster_spot.errors[:slot]).to include("is not valid for QB")
  end

  it "enforces slot capacity per team" do
    another_qb = Player.create!(full_name: "Joe Burrow", nfl_team: "CIN", position: "QB", active: true)
    roster_spot = described_class.new(
      league: leagues(:one),
      fantasy_team: fantasy_teams(:one),
      player: another_qb,
      added_by: users(:one),
      slot: :qb
    )

    expect(roster_spot).not_to be_valid
    expect(roster_spot.errors[:slot]).to include("is full for QB")
  end
end
