require "rails_helper"

RSpec.describe Nfl::ImportWeek do
  fixtures :all

  describe "#call" do
    let(:client_class) do
      Class.new do
        def initialize(payload)
          @payload = payload
        end

        def fetch_week(season_year:, week_label:)
          @payload
        end
      end
    end
    let(:season_year) { 2026 }
    let(:week_label) { "Week 1" }

    it "imports games and stat lines and syncs player kickoff/external id" do
      start_time = 2.days.from_now.change(usec: 0)
      payload = payload_for_known_player(start_time)
      client = client_class.new(payload)

      result = nil
      expect do
        expect do
          result = described_class.new(season_year: season_year, week_label: week_label, client: client).call
        end.to change(PlayerStatLine, :count).by(1)
      end.to change(NflGame, :count).by(1)

      expect(result).to be_success
      expect(result.warnings).to be_empty
      imported_game = NflGame.find_by!(external_game_id: "2026-W1-BUF-KC")
      imported_line = PlayerStatLine.find_by!(nfl_game: imported_game, external_player_id: "nfl-0001")
      expect(imported_line.player).to eq(players(:one))
      expect(players(:one).reload.kickoff_at.to_i).to eq(start_time.to_i)
      expect(players(:one).external_player_id).to eq("nfl-0001")
    end

    it "returns warnings when a player cannot be matched" do
      payload = payload_for_unknown_player
      client = client_class.new(payload)

      result = described_class.new(season_year: season_year, week_label: "Week 2", client: client).call

      expect(result).to be_success
      expect(result.warnings).not_to be_empty
      expect(PlayerStatLine.find_by!(external_player_id: "unknown-1").player).to be_nil
    end

    def payload_for_known_player(start_time)
      {
        games: [
          base_game_payload(external_game_id: "2026-W1-BUF-KC", starts_at: start_time, status: "scheduled", away_team_code: "buf", home_team_code: "kc", away_score: 21, home_score: 24).merge(
            player_stats: [ known_player_stat_payload ]
          )
        ]
      }
    end

    def payload_for_unknown_player
      {
        games: [
          base_game_payload(external_game_id: "2026-W2-MIN-GB", starts_at: 3.days.from_now, status: "final", away_team_code: "MIN", home_team_code: "GB", week_label: "Week 2").merge(
            player_stats: [ unknown_player_stat_payload ]
          )
        ]
      }
    end

    def base_game_payload(external_game_id:, starts_at:, status:, away_team_code:, home_team_code:, away_score: nil, home_score: nil, week_label: nil)
      {
        external_game_id: external_game_id,
        season_year: season_year,
        week_label: week_label || self.week_label,
        starts_at: starts_at.iso8601,
        status: status,
        away_team_code: away_team_code,
        home_team_code: home_team_code,
        away_score: away_score,
        home_score: home_score
      }
    end

    def known_player_stat_payload
      {
        external_player_id: "nfl-0001",
        full_name: "Patrick Mahomes",
        team_code: "kc",
        position: "qb",
        passing_yards: 300,
        passing_tds: 2,
        interceptions: 1,
        rushing_yards: 18,
        rushing_tds: 0,
        receptions: 0,
        receiving_yards: 0,
        receiving_tds: 0,
        fumbles_lost: 0
      }
    end

    def unknown_player_stat_payload
      {
        external_player_id: "unknown-1",
        full_name: "Unknown Player",
        team_code: "MIN",
        position: "WR"
      }
    end
  end
end
