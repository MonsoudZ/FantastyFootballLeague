require "rails_helper"

RSpec.describe LeagueTransaction, type: :model do
  fixtures :all

  it "defines add/drop transaction types" do
    expect(described_class.transaction_types.keys).to contain_exactly("add_player", "drop_player")
  end

  it "requires the fantasy team to belong to the same league" do
    transaction = described_class.new(
      league: leagues(:one),
      fantasy_team: fantasy_teams(:two),
      player: players(:two),
      performed_by: users(:one),
      transaction_type: :add_player
    )

    expect(transaction).not_to be_valid
  end
end
