require "rails_helper"

RSpec.describe NflImportRun, type: :model do
  fixtures :all

  it "requires non-negative import counters" do
    import_run = described_class.new(
      league: leagues(:one),
      performed_by: users(:one),
      provider_key: "file",
      season_year: 2026,
      week_label: "Week 1",
      message: "Failed import",
      imported_games_count: -1,
      imported_stat_lines_count: 0
    )

    expect(import_run).not_to be_valid
  end

  it "supports pending, success, and failed statuses" do
    import_run = described_class.create!(
      league: leagues(:one),
      performed_by: users(:one),
      provider_key: "file",
      season_year: 2026,
      week_label: "Week 1",
      message: "Queued import",
      status: :pending
    )

    expect(import_run).to be_status_pending
    import_run.update!(status: :success)
    expect(import_run).to be_status_success
    import_run.update!(status: :failed)
    expect(import_run).to be_status_failed
  end

  it "classifies failure reasons for failed runs" do
    import_run = described_class.create!(
      league: leagues(:one),
      performed_by: users(:one),
      provider_key: "file",
      season_year: 2026,
      week_label: "Week 3",
      message: "Invalid NFL payload: missing external_game_id",
      status: :failed
    )

    expect(import_run.failure_reason).to eq("Payload Error")

    import_run.update!(message: "NFL sync failed: Net::ReadTimeout")
    expect(import_run.failure_reason).to eq("System Error")
  end

  it "returns status badge class tokens" do
    import_run = described_class.create!(
      league: leagues(:one),
      performed_by: users(:one),
      provider_key: "file",
      season_year: 2026,
      week_label: "Week 1",
      message: "Queued import",
      status: :pending
    )

    expect(import_run.status_badge_class).to eq("pending")
    import_run.update!(status: :success)
    expect(import_run.status_badge_class).to eq("success")
    import_run.update!(status: :failed)
    expect(import_run.status_badge_class).to eq("failed")
  end
end
