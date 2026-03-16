require "rails_helper"

RSpec.describe "PeriodScores", type: :request do
  fixtures :all

  let(:league) { leagues(:one) }
  let(:team) { fantasy_teams(:one) }

  before do
    sign_in users(:one)
  end

  describe "POST /leagues/:league_id/period_scores" do
    it "creates a period score" do
      expect do
        post league_period_scores_path(league), params: {
          period_label: "Week 2",
          scores: {
            team.id.to_s => { points: "120.5", bench_points: "42.1" }
          }
        }
      end.to change(PeriodScore, :count).by(1)

      expect(response).to redirect_to(league_path(league))
    end

    it "does not allow editing a locked period" do
      league.lock_period_scores!(
        period_label: "Week 2",
        season_year: 2026,
        week_label: "Week 2",
        locked_by: users(:one),
        source: "manual"
      )

      expect do
        post league_period_scores_path(league), params: {
          period_label: "Week 2",
          scores: {
            team.id.to_s => { points: "120.5", bench_points: "42.1" }
          }
        }
      end.not_to change { PeriodScore.where(league:, period_label: "Week 2").count }

      expect(response).to redirect_to(league_path(league))
    end
  end

  describe "POST /leagues/:league_id/period_scores/auto_calculate" do
    it "auto-calculates scores from imported nfl stats for commissioners" do
      setup_auto_score_payload

      expect do
        post auto_calculate_league_period_scores_path(league), params: {
          auto_score: { season_year: 2026, week_label: "Week 2", period_label: "Week 2" }
        }
      end.to change { PeriodScore.where(league: league, period_label: "Week 2").count }.by(2)

      team_one_score = PeriodScore.find_by!(league: league, fantasy_team: fantasy_teams(:one), period_label: "Week 2")
      expect(team_one_score.points).to eq(BigDecimal("16.0"))
      expect(team_one_score.bench_points).to eq(BigDecimal("19.5"))
      expect(response).to redirect_to(league_path(league))
    end

    it "does not auto-calculate a locked period" do
      setup_auto_score_payload
      league.lock_period_scores!(
        period_label: "Week 2",
        season_year: 2026,
        week_label: "Week 2",
        locked_by: users(:one),
        source: "manual"
      )

      expect do
        post auto_calculate_league_period_scores_path(league), params: {
          auto_score: { season_year: 2026, week_label: "Week 2", period_label: "Week 2" }
        }
      end.not_to change { PeriodScore.where(league: league, period_label: "Week 2").count }

      expect(response).to redirect_to(league_path(league))
    end

    it "denies non-commissioners" do
      sign_in users(:two)

      post auto_calculate_league_period_scores_path(league), params: {
        auto_score: { season_year: 2026, week_label: "Week 2", period_label: "Week 2" }
      }

      expect(response).to redirect_to(leagues_path)
    end

    def setup_auto_score_payload
      players(:two).update!(external_player_id: "nfl-0002")
      league.roster_spots.create!(fantasy_team: fantasy_teams(:one), player: players(:two), added_by: users(:one), slot: :bench)
      game = NflGame.create!(
        external_game_id: "2026-W2-KC-SF",
        season_year: 2026,
        week_label: "Week 2",
        starts_at: 1.day.from_now,
        status: :final,
        away_team_code: "KC",
        home_team_code: "SF"
      )
      PlayerStatLine.create!(
        nfl_game: game,
        player: players(:one),
        external_player_id: "nfl-0001",
        team_code: "KC",
        position: "QB",
        fantasy_points: 0,
        passing_yards: 250,
        passing_tds: 2,
        interceptions: 1
      )
      PlayerStatLine.create!(
        nfl_game: game,
        external_player_id: "nfl-0002",
        team_code: "SF",
        position: "RB",
        fantasy_points: 0,
        rushing_yards: 80,
        rushing_tds: 1,
        receptions: 3,
        receiving_yards: 25
      )
      PlayerStatLine.create!(
        nfl_game: game,
        player: players(:three),
        external_player_id: "nfl-0003",
        team_code: "MIN",
        position: "WR",
        fantasy_points: 0,
        receptions: 4,
        receiving_yards: 95,
        receiving_tds: 1
      )
    end
  end
end
