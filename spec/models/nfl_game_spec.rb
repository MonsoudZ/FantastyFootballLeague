require "rails_helper"

RSpec.describe NflGame, type: :model do
  it "normalizes team codes to uppercase" do
    game = build_game(external_game_id: "2026-W1-BUF-KC", away_team_code: "buf", home_team_code: "kc")
    game.save!

    expect(game.away_team_code).to eq("BUF")
    expect(game.home_team_code).to eq("KC")
  end

  it "requires unique external game ids" do
    build_game(external_game_id: "2026-W1-SEA-SF").save!
    duplicate = build_game(external_game_id: "2026-W1-SEA-SF")

    expect(duplicate).not_to(be_valid)
  end

  def build_game(external_game_id:, away_team_code: "SEA", home_team_code: "SF")
    described_class.new(
      external_game_id: external_game_id,
      season_year: 2026,
      week_label: "Week 1",
      starts_at: 1.day.from_now,
      status: :scheduled,
      away_team_code: away_team_code,
      home_team_code: home_team_code
    )
  end
end
