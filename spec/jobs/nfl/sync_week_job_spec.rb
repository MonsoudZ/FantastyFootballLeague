require "rails_helper"

RSpec.describe Nfl::SyncWeekJob, type: :job do
  fixtures :all

  describe "#perform" do
    let(:league) { leagues(:one) }
    let(:commissioner) { users(:one) }
    let(:import_run) do
      NflImportRun.create!(
        league: league,
        performed_by: commissioner,
        provider_key: "file",
        season_year: 2026,
        week_label: "Week 9",
        status: :pending,
        message: "NFL sync queued."
      )
    end

    it "marks run successful and appends auto-score message when enabled" do
      import_result = successful_import_result
      auto_score_result = successful_auto_score_result

      stub_import_result(import_result)
      stub_auto_score_result(auto_score_result)

      perform_job(auto_score: true)

      expect_successful_run_with_auto_score(import_run.reload)
    end

    it "marks run failed when import fails and skips auto-score" do
      import_result = failed_import_result
      stub_import_result(import_result)
      allow(Scoring::AutoCalculatePeriodScores).to receive(:new)

      perform_job(auto_score: true)

      expect_failed_run(import_run.reload)
      expect(Scoring::AutoCalculatePeriodScores).not_to have_received(:new)
    end

    it "skips auto-score when auto_score is false" do
      import_result = successful_import_result
      stub_import_result(import_result)
      allow(Scoring::AutoCalculatePeriodScores).to receive(:new)

      perform_job(auto_score: false)

      updated_run = import_run.reload
      expect(updated_run).to be_status_success
      expect(updated_run.message).to eq("Imported 1 game entry and 2 player stat line entries.")
      expect(Scoring::AutoCalculatePeriodScores).not_to have_received(:new)
    end

    def build_import_result(success:, message:, warnings: [], imported_games_count: 1, imported_stat_lines_count: 2)
      instance_double(
        Nfl::ImportWeek::Result,
        success?: success,
        message: message,
        warnings: warnings,
        imported_games_count: imported_games_count,
        imported_stat_lines_count: imported_stat_lines_count
      )
    end

    def successful_import_result
      build_import_result(success: true, message: "Imported 1 game entry and 2 player stat line entries.")
    end

    def failed_import_result
      build_import_result(
        success: false,
        message: "Invalid NFL payload: missing external_game_id",
        warnings: [ "Missing keys." ],
        imported_games_count: 0,
        imported_stat_lines_count: 0
      )
    end

    def successful_auto_score_result
      instance_double(
        Scoring::AutoCalculatePeriodScores::Result,
        success?: true,
        message: "Auto-calculated 2 score entries for Week 9."
      )
    end

    def stub_import_result(import_result)
      client = instance_double(Nfl::Providers::FileClient)
      importer = instance_double(Nfl::ImportWeek, call: import_result)
      allow(Nfl::ClientFactory).to receive(:build).with(provider_key: "file").and_return(client)
      allow(Nfl::ImportWeek).to receive(:new).with(season_year: 2026, week_label: "Week 9", client: client).and_return(importer)
    end

    def stub_auto_score_result(auto_score_result)
      auto_score_service = instance_double(Scoring::AutoCalculatePeriodScores, call: auto_score_result)
      allow(Scoring::AutoCalculatePeriodScores).to receive(:new).with(
        league: league,
        period_label: "Week 9",
        season_year: 2026,
        week_label: "Week 9"
      ).and_return(auto_score_service)
    end

    def perform_job(auto_score:)
      described_class.perform_now(
        import_run_id: import_run.id,
        season_year: 2026,
        week_label: "Week 9",
        provider_key: "file",
        auto_score: auto_score,
        period_label: "Week 9"
      )
    end

    def expect_successful_run_with_auto_score(updated_run)
      expect(updated_run).to be_status_success
      expect(updated_run.message).to include("Imported 1 game entry")
      expect(updated_run.message).to include("Auto-calculated 2 score entries for Week 9.")
      expect(updated_run.started_at).to be_present
      expect(updated_run.finished_at).to be_present
      expect(updated_run.imported_games_count).to eq(1)
      expect(updated_run.imported_stat_lines_count).to eq(2)
    end

    def expect_failed_run(updated_run)
      expect(updated_run).to be_status_failed
      expect(updated_run.message).to eq("Invalid NFL payload: missing external_game_id")
      expect(updated_run.warnings).to eq([ "Missing keys." ])
    end
  end
end
