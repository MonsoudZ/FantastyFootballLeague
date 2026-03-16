require "rails_helper"

RSpec.describe "Leagues", type: :request do
  fixtures :all

  let(:league) { leagues(:one) }
  let(:commissioner) { users(:one) }
  let(:league_params) do
    {
      name: "Sunday Eliminator",
      competition_phase: "regular_season",
      elimination_mode: "guillotine",
      draft_type: "auction",
      draft_rounds: 18,
      draft_pick_seconds: 75,
      auction_budget: 250,
      draft_randomize_order: false,
      draft_third_round_reversal: false,
      eliminate_per_period: 1,
      tiebreaker: "bench_points",
      waiver_on_elimination: true,
      waiver_claim_mode: "faab",
      waiver_window_hours: 36,
      lineup_lock: "per_game_kickoff"
    }
  end

  before do
    sign_in commissioner
  end

  describe "GET /leagues" do
    it "returns success" do
      get leagues_path
      expect(response).to have_http_status(:ok)
    end
  end

  describe "GET /leagues/:id" do
    it "returns success" do
      get league_path(league)
      expect(response).to have_http_status(:ok)
    end
  end

  describe "GET /leagues/new" do
    it "returns success" do
      get new_league_path
      expect(response).to have_http_status(:ok)
    end
  end

  describe "POST /leagues" do
    it "creates a league and commissioner membership" do
      expect do
        expect do
          post leagues_path, params: { league: league_params }
        end.to change(LeagueMembership, :count).by(1)
      end.to change(League, :count).by(1)

      created_league = League.order(:created_at).last
      expect(response).to redirect_to(league_path(created_league))
    end

    it "persists waiver settings from params" do
      post leagues_path, params: { league: league_params }

      created_league = League.order(:created_at).last
      expect(created_league.waiver_claim_mode).to eq("faab")
      expect(created_league.waiver_window_hours).to eq(36)
      expect(created_league.draft_type).to eq("auction")
      expect(created_league.draft_rounds).to eq(18)
      expect(created_league.draft_pick_seconds).to eq(75)
      expect(created_league.auction_budget).to eq(250)
      expect(created_league.draft_randomize_order).to be(false)
    end

    it "creates standard-mode leagues" do
      post leagues_path, params: { league: league_params.merge(elimination_mode: "standard") }

      created_league = League.order(:created_at).last
      expect(created_league.elimination_mode).to eq("standard")
    end
  end

  describe "POST /leagues/:id/advance_period" do
    it "redirects to league show page" do
      post advance_period_league_path(league)
      expect(response).to redirect_to(league_path(league))
    end
  end

  describe "POST /leagues/:id/sync_nfl_week" do
    include ActiveJob::TestHelper

    let(:sync_params) do
      {
        nfl_sync: {
          season_year: 2026,
          week_label: "Week 9",
          period_label: "Week 9",
          provider_key: "file",
          auto_score: "1"
        }
      }
    end

    around do |example|
      original_adapter = ActiveJob::Base.queue_adapter
      ActiveJob::Base.queue_adapter = :test
      clear_enqueued_jobs
      clear_performed_jobs
      example.run
      clear_enqueued_jobs
      clear_performed_jobs
      ActiveJob::Base.queue_adapter = original_adapter
    end

    it "queues a sync job and stores a pending import run for commissioners" do
      expect do
        post sync_nfl_week_league_path(league), params: sync_params
      end.to change(NflImportRun, :count).by(1)

      import_run = NflImportRun.order(:created_at).last
      expect(response).to redirect_to(league_path(league))
      expect(import_run).to be_status_pending
      expect(import_run.message).to eq("NFL sync queued.")
      expect(import_run.started_at).to be_nil
      expect_enqueued_sync_job(import_run:, auto_score: true)
    end

    it "queues job with auto_score false when disabled" do
      post sync_nfl_week_league_path(league), params: sync_params.deep_merge(nfl_sync: { auto_score: "0" })

      import_run = NflImportRun.order(:created_at).last
      expect_enqueued_sync_job(import_run:, auto_score: false)
      expect(response).to redirect_to(league_path(league))
    end

    it "denies non-commissioners" do
      sign_in users(:two)

      expect do
        post sync_nfl_week_league_path(league), params: sync_params
      end.not_to change(NflImportRun, :count)

      expect(response).to redirect_to(leagues_path)
      expect(Nfl::SyncWeekJob).not_to have_been_enqueued
    end

    def expect_enqueued_sync_job(import_run:, auto_score:)
      expect(Nfl::SyncWeekJob).to have_been_enqueued.with(
        import_run_id: import_run.id,
        season_year: 2026,
        week_label: "Week 9",
        provider_key: "file",
        auto_score: auto_score,
        period_label: "Week 9"
      )
    end
  end

  describe "PATCH /leagues/:id/update_lock" do
    it "allows commissioner to update period lock time" do
      lock_time = 2.days.from_now.change(sec: 0)

      patch update_lock_league_path(league), params: {
        league: { period_lock_at: lock_time }
      }

      expect(response).to redirect_to(league_path(league))
      expect(league.reload.period_lock_at.to_i).to eq(lock_time.to_i)
    end

    it "allows commissioner to clear period lock time" do
      league.update!(period_lock_at: 2.days.from_now)

      patch update_lock_league_path(league), params: {
        league: { period_lock_at: "" }
      }

      expect(response).to redirect_to(league_path(league))
      expect(league.reload.period_lock_at).to be_nil
    end

    it "allows commissioner to lock immediately" do
      now = Time.current

      patch update_lock_league_path(league), params: {
        league: { period_lock_at: now }
      }

      expect(response).to redirect_to(league_path(league))
      expect(league.reload.period_lock_at).to be_within(2.seconds).of(now)
    end

    it "denies non-commissioners" do
      sign_in users(:two)

      patch update_lock_league_path(league), params: {
        league: { period_lock_at: 2.days.from_now }
      }

      expect(response).to redirect_to(leagues_path)
      expect(league.reload.period_lock_at).to be_nil
    end
  end

  describe "PATCH /leagues/:id/update_draft_settings" do
    let(:draft_params) do
      {
        league: {
          draft_type: "snake",
          draft_rounds: 14,
          draft_pick_seconds: 120,
          auction_budget: 225,
          draft_randomize_order: "1",
          draft_third_round_reversal: "1"
        }
      }
    end

    it "allows commissioner to update draft settings" do
      patch update_draft_settings_league_path(league), params: draft_params

      expect(response).to redirect_to(league_path(league))
      league.reload
      expect(league.draft_type).to eq("snake")
      expect(league.draft_rounds).to eq(14)
      expect(league.draft_pick_seconds).to eq(120)
      expect(league.auction_budget).to eq(225)
      expect(league.draft_randomize_order).to be(true)
      expect(league.draft_third_round_reversal).to be(true)
    end

    it "denies non-commissioners" do
      sign_in users(:two)

      patch update_draft_settings_league_path(league), params: draft_params

      expect(response).to redirect_to(leagues_path)
      league.reload
      expect(league.draft_type).to eq("snake")
      expect(league.draft_rounds).to eq(16)
      expect(league.draft_pick_seconds).to eq(90)
      expect(league.auction_budget).to eq(200)
      expect(league.draft_randomize_order).to be(true)
      expect(league.draft_third_round_reversal).to be(false)
    end
  end

  describe "PATCH /leagues/:id/update_period_automation" do
    let(:automation_params) do
      {
        league: {
          auto_finalize_period: "1",
          period_auto_finalize_with_auto_score: "0",
          period_auto_finalize_with_nfl_sync: "1",
          period_auto_finalize_sync_provider_key: "http_json",
          period_auto_finalize_day_of_week: 3,
          period_auto_finalize_hour: 2,
          period_auto_finalize_minute: 15,
          period_auto_finalize_time_zone: "Pacific Time (US & Canada)"
        }
      }
    end

    it "allows commissioner to update period automation settings" do
      patch update_period_automation_league_path(league), params: automation_params

      expect(response).to redirect_to(league_path(league))
      league.reload
      expect(league.auto_finalize_period).to be(true)
      expect(league.period_auto_finalize_with_auto_score).to be(false)
      expect(league.period_auto_finalize_with_nfl_sync).to be(true)
      expect(league.period_auto_finalize_sync_provider_key).to eq("http_json")
      expect(league.period_auto_finalize_day_of_week).to eq(3)
      expect(league.period_auto_finalize_hour).to eq(2)
      expect(league.period_auto_finalize_minute).to eq(15)
      expect(league.period_auto_finalize_time_zone).to eq("Pacific Time (US & Canada)")
    end

    it "denies non-commissioners" do
      sign_in users(:two)

      patch update_period_automation_league_path(league), params: automation_params

      expect(response).to redirect_to(leagues_path)
      league.reload
      expect(league.auto_finalize_period).to be(false)
      expect(league.period_auto_finalize_with_auto_score).to be(true)
      expect(league.period_auto_finalize_with_nfl_sync).to be(false)
      expect(league.period_auto_finalize_sync_provider_key).to eq("file")
      expect(league.period_auto_finalize_day_of_week).to eq(3)
      expect(league.period_auto_finalize_hour).to eq(2)
      expect(league.period_auto_finalize_minute).to eq(0)
      expect(league.period_auto_finalize_time_zone).to eq("Eastern Time (US & Canada)")
    end
  end

  describe "PATCH /leagues/:id/update_scoring_settings" do
    let(:scoring_params) do
      {
        league: {
          passing_yards_per_point: 20,
          passing_td_points: 6,
          interception_points: -1,
          rushing_yards_per_point: 12,
          rushing_td_points: 7,
          reception_points: 0.5,
          receiving_yards_per_point: 11,
          receiving_td_points: 7,
          fumble_lost_points: -3
        }
      }
    end

    it "allows commissioner to update scoring settings" do
      patch update_scoring_settings_league_path(league), params: scoring_params

      expect(response).to redirect_to(league_path(league))
      league.reload
      expect(league.passing_yards_per_point).to eq(BigDecimal("20.0"))
      expect(league.reception_points).to eq(BigDecimal("0.5"))
      expect(league.fumble_lost_points).to eq(BigDecimal("-3.0"))
    end

    it "denies non-commissioners" do
      sign_in users(:two)

      patch update_scoring_settings_league_path(league), params: scoring_params

      expect(response).to redirect_to(leagues_path)
      expect(league.reload.passing_yards_per_point).to eq(BigDecimal("25.0"))
    end
  end

  describe "POST /leagues/:id/lock_period_scores" do
    let(:lock_params) do
      {
        period_snapshot: {
          period_label: "Week 2",
          season_year: 2026,
          week_label: "Week 2"
        }
      }
    end

    it "locks a period snapshot for commissioners" do
      expect do
        post lock_period_scores_league_path(league), params: lock_params
      end.to change(PeriodScoreSnapshot, :count).by(1)

      snapshot = PeriodScoreSnapshot.order(:created_at).last
      expect(response).to redirect_to(league_path(league))
      expect(snapshot.league_id).to eq(league.id)
      expect(snapshot.period_label).to eq("Week 2")
      expect(snapshot.locked_by_id).to eq(commissioner.id)
      expect(snapshot.scoring_rules).to include("passing_yards_per_point" => "25.0")
    end

    it "does not create duplicate snapshots for the same period" do
      post lock_period_scores_league_path(league), params: lock_params

      expect do
        post lock_period_scores_league_path(league), params: lock_params
      end.not_to change(PeriodScoreSnapshot, :count)

      expect(response).to redirect_to(league_path(league))
    end

    it "denies non-commissioners" do
      sign_in users(:two)

      expect do
        post lock_period_scores_league_path(league), params: lock_params
      end.not_to change(PeriodScoreSnapshot, :count)

      expect(response).to redirect_to(leagues_path)
    end
  end

  describe "PATCH /leagues/:id/update_waiver_automation" do
    it "allows commissioner to enable automation and set day/time schedule" do
      patch update_waiver_automation_league_path(league), params: {
        league: {
          auto_process_waivers: "1",
          waiver_auto_process_day_of_week: 3,
          waiver_auto_process_hour: 2,
          waiver_auto_process_minute: 15,
          waiver_auto_process_time_zone: "Pacific Time (US & Canada)"
        }
      }

      expect(response).to redirect_to(league_path(league))
      expect(league.reload.auto_process_waivers).to be(true)
      expect(league.waiver_auto_process_day_of_week).to eq(3)
      expect(league.waiver_auto_process_hour).to eq(2)
      expect(league.waiver_auto_process_minute).to eq(15)
      expect(league.waiver_auto_process_time_zone).to eq("Pacific Time (US & Canada)")
    end

    it "denies non-commissioners" do
      sign_in users(:two)

      patch update_waiver_automation_league_path(league), params: {
        league: {
          auto_process_waivers: "1",
          waiver_auto_process_day_of_week: 5,
          waiver_auto_process_hour: 5,
          waiver_auto_process_minute: 30,
          waiver_auto_process_time_zone: "Pacific Time (US & Canada)"
        }
      }

      expect(response).to redirect_to(leagues_path)
      expect(league.reload.auto_process_waivers).to be(false)
      expect(league.waiver_auto_process_day_of_week).to eq(3)
      expect(league.waiver_auto_process_hour).to eq(2)
      expect(league.waiver_auto_process_minute).to eq(0)
      expect(league.waiver_auto_process_time_zone).to eq("Eastern Time (US & Canada)")
    end
  end
end
