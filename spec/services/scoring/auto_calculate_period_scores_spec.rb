require "rails_helper"

RSpec.describe Scoring::AutoCalculatePeriodScores do
  fixtures :all

  describe "#call" do
    let(:league) { leagues(:one) }

    it "calculates starter and bench totals from imported stats" do
      setup_week_two_stats

      result = described_class.new(
        league: league,
        period_label: "Week 2",
        season_year: 2026,
        week_label: "Week 2"
      ).call

      expect(result).to be_success
      expect(result.updated_count).to eq(2)
      expect_week_two_scores
      expect(PlayerStatLine.find_by!(external_player_id: "nfl-0001").fantasy_points).to eq(BigDecimal("16.0"))
      expect(PlayerStatLine.find_by!(external_player_id: "nfl-0002").fantasy_points).to eq(BigDecimal("19.5"))
    end

    it "fails when period scores are already locked" do
      league.lock_period_scores!(
        period_label: "Week 2",
        season_year: 2026,
        week_label: "Week 2",
        locked_by: users(:one),
        source: "manual"
      )

      result = described_class.new(
        league: league,
        period_label: "Week 2",
        season_year: 2026,
        week_label: "Week 2"
      ).call

      expect(result).not_to be_success
      expect(result.message).to eq("Scores are locked for Week 2. Snapshot is already finalized.")
    end

    it "fails when no imported games are available for the week" do
      result = described_class.new(
        league: league,
        period_label: "Week 9",
        season_year: 2026,
        week_label: "Week 9"
      ).call

      expect(result).not_to be_success
      expect(result.message).to eq("No imported NFL games found for 2026 Week 9.")
      expect(PeriodScore.find_by(league: league, period_label: "Week 9")).to be_nil
    end

    def create_nfl_game(season_year:, week_label:, external_game_id:)
      NflGame.create!(
        external_game_id: external_game_id,
        season_year: season_year,
        week_label: week_label,
        starts_at: 1.day.from_now,
        status: :final,
        away_team_code: "AWY",
        home_team_code: "HME"
      )
    end

    def create_stat_line(game:, external_player_id:, team_code:, position:, player: nil, attrs: {})
      PlayerStatLine.create!(
        nfl_game: game,
        player: player,
        external_player_id: external_player_id,
        team_code: team_code,
        position: position,
        fantasy_points: 0,
        **attrs
      )
    end

    def setup_week_two_stats
      players(:two).update!(external_player_id: "nfl-0002")
      league.roster_spots.create!(fantasy_team: fantasy_teams(:one), player: players(:two), added_by: users(:one), slot: :bench)
      game = create_nfl_game(season_year: 2026, week_label: "Week 2", external_game_id: "2026-W2-KC-SF")
      create_stat_line(
        game:,
        player: players(:one),
        external_player_id: "nfl-0001",
        team_code: "KC",
        position: "QB",
        attrs: { passing_yards: 250, passing_tds: 2, interceptions: 1 }
      )
      create_stat_line(
        game:,
        player: nil,
        external_player_id: "nfl-0002",
        team_code: "SF",
        position: "RB",
        attrs: { rushing_yards: 80, rushing_tds: 1, receptions: 3, receiving_yards: 25 }
      )
      create_stat_line(
        game:,
        player: players(:three),
        external_player_id: "nfl-0003",
        team_code: "MIN",
        position: "WR",
        attrs: { receptions: 4, receiving_yards: 95, receiving_tds: 1 }
      )
    end

    def expect_week_two_scores
      team_one_score = PeriodScore.find_by!(league: league, fantasy_team: fantasy_teams(:one), period_label: "Week 2")
      team_three_score = PeriodScore.find_by!(league: league, fantasy_team: fantasy_teams(:three), period_label: "Week 2")
      expect(team_one_score.points).to eq(BigDecimal("16.0"))
      expect(team_one_score.bench_points).to eq(BigDecimal("19.5"))
      expect(team_three_score.points).to eq(BigDecimal("19.5"))
      expect(team_three_score.bench_points).to eq(BigDecimal("0"))
    end
  end
end
