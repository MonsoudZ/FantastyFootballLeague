require "rails_helper"

RSpec.describe FantasyTeam, type: :model do
  fixtures :all

  it "requires owner to be a member of the league" do
    outsider = User.create!(
      email: "team-outsider@example.com",
      password: "password123",
      password_confirmation: "password123"
    )

    team = described_class.new(
      league: leagues(:one),
      user: outsider,
      name: "Outsider Team",
      manager_name: "External GM"
    )

    expect(team).not_to be_valid
    expect(team.errors[:user]).to include("must belong to the league")
  end

  it "assigns the next waiver priority on create" do
    team = leagues(:one).fantasy_teams.create!(
      user: users(:one),
      name: "Late Entry",
      manager_name: "Late Manager"
    )

    expect(team.waiver_priority_position).to eq(3)
  end

  it "finds next open lineup slot for a player position" do
    team = fantasy_teams(:one)

    expect(team.next_open_slot_for("QB")).to eq(:bench)
    expect(team.next_open_slot_for("RB")).to eq(:rb)
  end
end
