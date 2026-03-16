require "rails_helper"

RSpec.describe Player, type: :model do
  fixtures :all

  it "accepts supported positions" do
    expect(described_class::POSITIONS).to include("QB", "RB", "WR", "TE", "K", "DST")
  end

  it "rejects unsupported positions" do
    player = described_class.new(full_name: "Invalid Position", nfl_team: "FA", position: "LB", active: true)
    expect(player).not_to be_valid
  end
end
