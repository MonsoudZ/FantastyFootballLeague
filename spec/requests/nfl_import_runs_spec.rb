require "rails_helper"

RSpec.describe "NflImportRuns", type: :request do
  fixtures :all
  include ActiveJob::TestHelper

  let(:league) { leagues(:one) }
  let(:commissioner) { users(:one) }
  let!(:failed_run) do
    league.nfl_import_runs.create!(
      performed_by: commissioner,
      provider_key: "file",
      season_year: 2026,
      week_label: "Week 8",
      status: :failed,
      message: "Invalid NFL payload: missing external_game_id"
    )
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

  before do
    sign_in commissioner
  end

  describe "POST /leagues/:league_id/nfl_import_runs/:id/retry" do
    it "queues a retry run for commissioners" do
      expect do
        post retry_league_nfl_import_run_path(league, failed_run), params: {
          retry: { auto_score: "1", period_label: "Week 8" }
        }
      end.to change(NflImportRun, :count).by(1)

      retried_run = league.nfl_import_runs.order(:created_at).last
      expect_retry_run_and_job(retried_run)
      expect(response).to redirect_to(league_path(league))
    end

    it "rejects retry for non-failed runs" do
      succeeded_run = league.nfl_import_runs.create!(
        performed_by: commissioner,
        provider_key: "file",
        season_year: 2026,
        week_label: "Week 7",
        status: :success,
        message: "Imported 4 game entries."
      )

      expect do
        post retry_league_nfl_import_run_path(league, succeeded_run)
      end.not_to change(NflImportRun, :count)

      expect(response).to redirect_to(league_path(league))
      expect(Nfl::SyncWeekJob).not_to have_been_enqueued
    end

    it "denies non-commissioners" do
      sign_in users(:two)

      expect do
        post retry_league_nfl_import_run_path(league, failed_run)
      end.not_to change(NflImportRun, :count)

      expect(response).to redirect_to(leagues_path)
      expect(Nfl::SyncWeekJob).not_to have_been_enqueued
    end

    def expect_retry_run_and_job(retried_run)
      expect(retried_run).to be_status_pending
      expect(retried_run.provider_key).to eq("file")
      expect(retried_run.season_year).to eq(2026)
      expect(retried_run.week_label).to eq("Week 8")
      expect(Nfl::SyncWeekJob).to have_been_enqueued.with(
        import_run_id: retried_run.id,
        season_year: 2026,
        week_label: "Week 8",
        provider_key: "file",
        auto_score: true,
        period_label: "Week 8"
      )
    end
  end
end
