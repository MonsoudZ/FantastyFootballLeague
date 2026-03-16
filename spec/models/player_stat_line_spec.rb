require "rails_helper"

RSpec.describe PlayerStatLine, type: :model do
  fixtures :all

  it "normalizes stat line codes" do
    game = create_game(external_game_id: "2026-W2-DAL-PHI", away_team_code: "dal", home_team_code: "phi")
    line = described_class.create!(
      nfl_game: game,
      player: players(:one),
      external_player_id: "  ext-1 ",
      team_code: "kc",
      position: "qb"
    )

    expect(line.external_player_id).to eq("ext-1")
    expect(line.team_code).to eq("KC")
    expect(line.position).to eq("QB")
  end

  it "rejects unsupported positions" do
    line = described_class.new(
      nfl_game: create_game(external_game_id: "2026-W3-MIA-NYJ"),
      external_player_id: "ext-2",
      team_code: "MIA",
      position: "LB"
    )

    expect(line).not_to be_valid
  end

  def create_game(external_game_id:, away_team_code: "MIA", home_team_code: "NYJ")
    NflGame.create!(
      external_game_id: external_game_id,
      season_year: 2026,
      week_label: "Week 2",
      starts_at: 2.days.from_now,
      status: :scheduled,
      away_team_code: away_team_code,
      home_team_code: home_team_code
    )
  end
end
