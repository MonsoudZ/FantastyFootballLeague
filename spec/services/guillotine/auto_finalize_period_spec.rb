require "rails_helper"

RSpec.describe Guillotine::AutoFinalizePeriod do
  fixtures :all

  describe "#call" do
    let(:league) { leagues(:one) }
    let(:commissioner) { users(:one) }

    it "locks and advances period when scores are ready" do
      league.update!(period_auto_finalize_with_auto_score: false)

      result = nil
      expect do
        result = described_class.new(league: league, performed_by: commissioner).call
      end.to change(PeriodScoreSnapshot, :count).by(1)

      snapshot = PeriodScoreSnapshot.order(:created_at).last
      expect(result).to be_success
      expect(snapshot.period_label).to eq("Week 1")
      expect(snapshot.source).to eq("automation")
      expect(league.reload.current_period_label).to eq("Week 2")
    end

    it "does not create a second snapshot when period is already locked" do
      league.update!(period_auto_finalize_with_auto_score: false)
      league.lock_period_scores!(
        period_label: "Week 1",
        season_year: 2026,
        week_label: "Week 1",
        locked_by: commissioner,
        source: "manual"
      )

      result = nil
      expect do
        result = described_class.new(league: league, performed_by: commissioner).call
      end.not_to change(PeriodScoreSnapshot, :count)

      expect(result).to be_success
      expect(league.reload.current_period_label).to eq("Week 2")
    end

    it "returns failure and rolls back lock when elimination cannot advance" do
      frozen_league = create_league_without_period_scores(period_label: "Week 8")

      result = described_class.new(league: frozen_league, performed_by: users(:one)).call

      expect(result).not_to be_success
      expect(result.message).to include("Auto-score skipped: No imported NFL games found for")
      expect(result.message).to include("Missing scores for Week 8")
      expect(frozen_league.period_score_snapshots.where(period_label: "Week 8")).to be_empty
      expect(frozen_league.reload.current_period_label).to eq("Week 8")
    end

    it "syncs nfl data before finalizing when enabled" do
      league.update!(
        period_auto_finalize_with_nfl_sync: true,
        period_auto_finalize_sync_provider_key: "file",
        period_auto_finalize_with_auto_score: false
      )
      stub_sync_result(success: true, message: "Imported 1 game entry and 2 player stat line entries.")

      result = described_class.new(league: league, performed_by: commissioner).call

      expect(result).to be_success
      expect(result.message).to include("NFL sync: Imported 1 game entry and 2 player stat line entries.")
      expect(league.nfl_import_runs.order(:created_at).last).to be_status_success
      expect(league.reload.current_period_label).to eq("Week 2")
    end

    it "stops finalization when nfl sync fails" do
      league.update!(
        period_auto_finalize_with_nfl_sync: true,
        period_auto_finalize_sync_provider_key: "file",
        period_auto_finalize_with_auto_score: false
      )
      stub_sync_result(success: false, message: "Invalid NFL payload: missing external_game_id")

      result = described_class.new(league: league, performed_by: commissioner).call

      expect(result).not_to be_success
      expect(result.message).to eq("NFL sync failed: Invalid NFL payload: missing external_game_id")
      expect(league.period_score_snapshots.where(period_label: "Week 1")).to be_empty
      expect(league.reload.current_period_label).to eq("Week 1")
      expect(league.nfl_import_runs.order(:created_at).last).to be_status_failed
    end

    def create_league_without_period_scores(period_label:)
      league = League.create!(
        name: "No Scores Yet",
        current_period_label: period_label,
        period_auto_finalize_with_auto_score: true
      )
      league.league_memberships.create!(user: users(:one), role: :commissioner)
      league.league_memberships.create!(user: users(:two), role: :member)
      league.fantasy_teams.create!(user: users(:one), name: "Team Alpha", manager_name: "Alpha")
      league.fantasy_teams.create!(user: users(:two), name: "Team Beta", manager_name: "Beta")
      league
    end

    def stub_sync_result(success:, message:)
      result = instance_double(
        Nfl::ImportWeek::Result,
        success?: success,
        message: message,
        warnings: [],
        imported_games_count: 1,
        imported_stat_lines_count: 2
      )
      client = instance_double(Nfl::Providers::FileClient)
      importer = instance_double(Nfl::ImportWeek, call: result)
      allow(Nfl::ClientFactory).to receive(:build).with(provider_key: "file").and_return(client)
      allow(Nfl::ImportWeek).to receive(:new).with(season_year: 2026, week_label: "Week 1", client: client).and_return(importer)
    end
  end
end
