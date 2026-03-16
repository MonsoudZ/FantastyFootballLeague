class NflImportRun < ApplicationRecord
  belongs_to :league
  belongs_to :performed_by, class_name: "User"

  enum :status, { pending: 0, success: 1, failed: 2 }, prefix: true

  validates :provider_key, :week_label, :message, presence: true
  validates :season_year, numericality: { only_integer: true, greater_than_or_equal_to: 2000 }
  validates :imported_games_count, :imported_stat_lines_count,
            numericality: { only_integer: true, greater_than_or_equal_to: 0 }

  after_create_commit :broadcast_import_runs
  after_update_commit :broadcast_import_runs

  private

  def broadcast_import_runs
    recent_import_runs = league.nfl_import_runs.includes(:performed_by).order(created_at: :desc).limit(12)
    broadcast_replace_to(
      [ league, :nfl_import_runs ],
      target: ActionView::RecordIdentifier.dom_id(league, :nfl_import_runs),
      partial: "leagues/nfl_import_runs",
      locals: { league: league, recent_import_runs: recent_import_runs }
    )
  end

  public

  def status_badge_class
    return "pending" if status_pending?
    return "success" if status_success?

    "failed"
  end

  def failure_reason
    return unless status_failed?

    normalized_message = message.to_s.downcase
    return "Payload Error" if normalized_message.include?("invalid nfl payload")
    return "Provider Error" if normalized_message.include?("unsupported nfl provider")
    return "Provider API Error" if normalized_message.include?("request failed")
    return "Missing Source File" if normalized_message.include?("path not found")
    return "Malformed Data" if normalized_message.include?("invalid json") || normalized_message.include?("unable to parse")
    return "System Error" if normalized_message.start_with?("nfl sync failed:")

    "Import Error"
  end
end
