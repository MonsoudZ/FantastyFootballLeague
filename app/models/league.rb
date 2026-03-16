class League < ApplicationRecord
  PLAYOFF_ROUNDS = [
    "Wild Card",
    "Divisional",
    "Conference Championship",
    "Super Bowl"
  ].freeze

  ELIMINATION_METRICS = %w[round_points].freeze
  TIEBREAKERS = %w[bench_points alphabetical_team_name].freeze
  LINEUP_LOCKS = %w[per_game_kickoff full_round_lock].freeze
  WAIVER_WINDOW_HOURS_RANGE = 1..168
  WAIVER_AUTO_PROCESS_DAY_OF_WEEK_RANGE = 0..6
  WAIVER_AUTO_PROCESS_HOUR_RANGE = 0..23
  WAIVER_AUTO_PROCESS_MINUTE_RANGE = 0..59
  WAIVER_AUTO_PROCESS_DEFAULT_TIME_ZONE = "Eastern Time (US & Canada)".freeze
  PERIOD_AUTO_FINALIZE_DAY_OF_WEEK_RANGE = 0..6
  PERIOD_AUTO_FINALIZE_HOUR_RANGE = 0..23
  PERIOD_AUTO_FINALIZE_MINUTE_RANGE = 0..59
  PERIOD_AUTO_FINALIZE_DEFAULT_TIME_ZONE = "Eastern Time (US & Canada)".freeze
  PERIOD_AUTO_FINALIZE_PROVIDER_KEYS = %w[file http_json].freeze
  DRAFT_ROUNDS_RANGE = 1..30
  DRAFT_PICK_SECONDS_RANGE = 15..600
  AUCTION_BUDGET_RANGE = 10..5000
  SCORING_RULE_COLUMNS = %i[
    passing_yards_per_point
    passing_td_points
    interception_points
    rushing_yards_per_point
    rushing_td_points
    reception_points
    receiving_yards_per_point
    receiving_td_points
    fumble_lost_points
  ].freeze

  has_many :fantasy_teams, dependent: :destroy
  has_many :period_scores, dependent: :destroy
  has_many :elimination_events, dependent: :destroy
  has_many :league_memberships, dependent: :destroy
  has_many :users, through: :league_memberships
  has_many :league_invites, dependent: :destroy
  has_many :roster_spots, dependent: :destroy
  has_many :players, through: :roster_spots
  has_many :league_transactions, dependent: :destroy
  has_many :waiver_claims, dependent: :destroy
  has_many :nfl_import_runs, dependent: :destroy
  has_many :period_score_snapshots, dependent: :destroy
  has_many :drafts, dependent: :destroy

  enum :competition_phase, { regular_season: 0, nfl_playoffs: 1 }, prefix: true
  enum :elimination_mode, { guillotine: 0, standard: 1 }, prefix: true
  enum :draft_type, { snake: 0, auction: 1, linear: 2 }, prefix: true
  enum :waiver_claim_mode, { priority: 0, faab: 1 }, prefix: true

  validates :name, presence: true
  validates :draft_rounds,
            numericality: {
              only_integer: true,
              greater_than_or_equal_to: DRAFT_ROUNDS_RANGE.begin,
              less_than_or_equal_to: DRAFT_ROUNDS_RANGE.end
            }
  validates :draft_pick_seconds,
            numericality: {
              only_integer: true,
              greater_than_or_equal_to: DRAFT_PICK_SECONDS_RANGE.begin,
              less_than_or_equal_to: DRAFT_PICK_SECONDS_RANGE.end
            }
  validates :auction_budget,
            numericality: {
              only_integer: true,
              greater_than_or_equal_to: AUCTION_BUDGET_RANGE.begin,
              less_than_or_equal_to: AUCTION_BUDGET_RANGE.end
            }
  validates :draft_randomize_order, inclusion: { in: [ true, false ] }
  validates :draft_third_round_reversal, inclusion: { in: [ true, false ] }
  validates :eliminate_per_period, numericality: { only_integer: true, greater_than: 0 }
  validates :elimination_metric, inclusion: { in: ELIMINATION_METRICS }
  validates :tiebreaker, inclusion: { in: TIEBREAKERS }
  validates :lineup_lock, inclusion: { in: LINEUP_LOCKS }
  validates :current_period_label, presence: true
  validates :waiver_claim_mode, presence: true
  validates :waiver_window_hours,
            numericality: {
              only_integer: true,
              greater_than_or_equal_to: WAIVER_WINDOW_HOURS_RANGE.begin,
              less_than_or_equal_to: WAIVER_WINDOW_HOURS_RANGE.end
            }
  validates :auto_process_waivers, inclusion: { in: [ true, false ] }
  validates :waiver_auto_process_day_of_week,
            numericality: {
              only_integer: true,
              greater_than_or_equal_to: WAIVER_AUTO_PROCESS_DAY_OF_WEEK_RANGE.begin,
              less_than_or_equal_to: WAIVER_AUTO_PROCESS_DAY_OF_WEEK_RANGE.end
            }
  validates :waiver_auto_process_hour,
            numericality: {
              only_integer: true,
              greater_than_or_equal_to: WAIVER_AUTO_PROCESS_HOUR_RANGE.begin,
              less_than_or_equal_to: WAIVER_AUTO_PROCESS_HOUR_RANGE.end
            }
  validates :waiver_auto_process_minute,
            numericality: {
              only_integer: true,
              greater_than_or_equal_to: WAIVER_AUTO_PROCESS_MINUTE_RANGE.begin,
              less_than_or_equal_to: WAIVER_AUTO_PROCESS_MINUTE_RANGE.end
            }
  validates :auto_finalize_period, inclusion: { in: [ true, false ] }
  validates :period_auto_finalize_with_auto_score, inclusion: { in: [ true, false ] }
  validates :period_auto_finalize_with_nfl_sync, inclusion: { in: [ true, false ] }
  validates :period_auto_finalize_sync_provider_key, inclusion: { in: PERIOD_AUTO_FINALIZE_PROVIDER_KEYS }
  validates :period_auto_finalize_day_of_week,
            numericality: {
              only_integer: true,
              greater_than_or_equal_to: PERIOD_AUTO_FINALIZE_DAY_OF_WEEK_RANGE.begin,
              less_than_or_equal_to: PERIOD_AUTO_FINALIZE_DAY_OF_WEEK_RANGE.end
            }
  validates :period_auto_finalize_hour,
            numericality: {
              only_integer: true,
              greater_than_or_equal_to: PERIOD_AUTO_FINALIZE_HOUR_RANGE.begin,
              less_than_or_equal_to: PERIOD_AUTO_FINALIZE_HOUR_RANGE.end
            }
  validates :period_auto_finalize_minute,
            numericality: {
              only_integer: true,
              greater_than_or_equal_to: PERIOD_AUTO_FINALIZE_MINUTE_RANGE.begin,
              less_than_or_equal_to: PERIOD_AUTO_FINALIZE_MINUTE_RANGE.end
            }
  validate :waiver_auto_process_time_zone_supported
  validate :period_auto_finalize_time_zone_supported
  validates :passing_yards_per_point, :rushing_yards_per_point, :receiving_yards_per_point,
            numericality: { greater_than: 0 }
  validates :passing_td_points, :interception_points, :rushing_td_points, :reception_points,
            :receiving_td_points, :fumble_lost_points, numericality: true

  after_initialize :set_defaults, if: :new_record?

  def active_teams
    fantasy_teams.active
  end

  def member?(user)
    return false unless user

    league_memberships.exists?(user_id: user.id)
  end

  def commissioner?(user)
    return false unless user

    league_memberships.role_commissioner.exists?(user_id: user.id)
  end

  def user_with_email_in_league?(email)
    normalized_email = email.to_s.strip.downcase
    users.where("lower(email) = ?", normalized_email).exists?
  end

  def available_players
    Player.active.where.not(id: roster_spots.select(:player_id)).order(:position, :full_name)
  end

  def lineup_locked_for?(player: nil, at: Time.current)
    if lineup_lock == "full_round_lock"
      period_lock_at.present? && at >= period_lock_at
    elsif lineup_lock == "per_game_kickoff"
      player.present? && player.kickoff_at.present? && at >= player.kickoff_at
    else
      false
    end
  end

  def lineup_lock_reason_for(player: nil, at: Time.current)
    return unless lineup_locked_for?(player:, at:)

    if lineup_lock == "full_round_lock"
      "Lineups locked for #{current_period_label} at #{period_lock_at.strftime('%b %-d, %Y %l:%M %p')}."
    else
      "Lineups locked for #{player.full_name} at #{player.kickoff_at.strftime('%b %-d, %Y %l:%M %p')}."
    end
  end

  def lineup_lock_status(at: Time.current)
    if lineup_lock == "full_round_lock"
      return "No round lock scheduled" if period_lock_at.blank?
      return "Locked" if at >= period_lock_at

      "Open until #{period_lock_at.strftime('%b %-d, %Y %l:%M %p')}"
    else
      "Per-player game kickoff"
    end
  end

  def next_period_label
    if competition_phase_regular_season?
      current_week = current_period_label.to_s[/\d+/].to_i
      "Week #{[ current_week, 1 ].max + 1}"
    else
      index = PLAYOFF_ROUNDS.index(current_period_label)
      return PLAYOFF_ROUNDS.first unless index

      PLAYOFF_ROUNDS[[ index + 1, PLAYOFF_ROUNDS.length - 1 ].min]
    end
  end

  def waiver_auto_process_due?(at: Time.current)
    return false unless auto_process_waivers?
    scheduled_at = scheduled_waiver_auto_process_at_for_week(at:)
    return false if scheduled_at > at

    waiver_last_auto_processed_at.blank? || waiver_last_auto_processed_at < scheduled_at
  end

  def next_waiver_auto_process_at(at: Time.current)
    return unless auto_process_waivers?
    return at if waiver_auto_process_due?(at:)

    scheduled_at = scheduled_waiver_auto_process_at_for_week(at:)
    return scheduled_at if scheduled_at > at

    scheduled_at + 7.days
  end

  def waiver_auto_process_schedule_label
    "#{Date::DAYNAMES[waiver_auto_process_day_of_week]} at #{format('%02d:%02d', waiver_auto_process_hour, waiver_auto_process_minute)} (#{waiver_auto_process_time_zone})"
  end

  def period_auto_finalize_due?(at: Time.current)
    return false unless auto_finalize_period?
    scheduled_at = scheduled_period_auto_finalize_at_for_week(at:)
    return false if scheduled_at > at

    period_last_auto_finalized_at.blank? || period_last_auto_finalized_at < scheduled_at
  end

  def next_period_auto_finalize_at(at: Time.current)
    return unless auto_finalize_period?
    return at if period_auto_finalize_due?(at:)

    scheduled_at = scheduled_period_auto_finalize_at_for_week(at:)
    return scheduled_at if scheduled_at > at

    scheduled_at + 7.days
  end

  def period_auto_finalize_schedule_label
    "#{Date::DAYNAMES[period_auto_finalize_day_of_week]} at #{format('%02d:%02d', period_auto_finalize_hour, period_auto_finalize_minute)} (#{period_auto_finalize_time_zone})"
  end

  def period_scores_locked?(period_label:)
    period_score_snapshots.exists?(period_label: period_label)
  end

  def period_score_snapshot_for(period_label:)
    period_score_snapshots.includes(:locked_by).find_by(period_label: period_label)
  end

  def scoring_rules_snapshot
    SCORING_RULE_COLUMNS.index_with { |column| public_send(column).to_s }
  end

  def lock_period_scores!(period_label:, season_year:, week_label:, locked_by:, source: "manual")
    period_score_snapshots.create!(
      period_label: period_label,
      season_year: season_year,
      week_label: week_label,
      source: source,
      scoring_rules: scoring_rules_snapshot,
      locked_by: locked_by,
      locked_at: Time.current
    )
  end

  def waiver_auto_process_time_zone_options
    ActiveSupport::TimeZone.all.map do |time_zone|
      [ "(UTC#{time_zone.formatted_offset}) #{time_zone.name}", time_zone.name ]
    end
  end

  def format_in_waiver_auto_process_time_zone(time)
    return "Never" if time.blank?

    time.in_time_zone(waiver_time_zone).strftime("%b %-d, %Y %l:%M %p %Z")
  end

  def format_in_period_auto_finalize_time_zone(time)
    return "Never" if time.blank?

    time.in_time_zone(period_auto_finalize_time_zone_value).strftime("%b %-d, %Y %l:%M %p %Z")
  end

  private

  def set_defaults
    self.competition_phase ||= :regular_season
    self.elimination_mode ||= :guillotine
    self.draft_rounds ||= 16
    self.draft_type ||= :snake
    self.draft_pick_seconds ||= 90
    self.auction_budget ||= 200
    self.draft_randomize_order = true if draft_randomize_order.nil?
    self.draft_third_round_reversal = false if draft_third_round_reversal.nil?
    self.eliminate_per_period ||= 1
    self.elimination_metric ||= "round_points"
    self.tiebreaker ||= "bench_points"
    self.waiver_on_elimination = true if waiver_on_elimination.nil?
    self.waiver_claim_mode ||= :priority
    self.waiver_window_hours ||= 24
    self.auto_process_waivers = false if auto_process_waivers.nil?
    self.waiver_auto_process_day_of_week ||= 3
    self.waiver_auto_process_hour ||= 2
    self.waiver_auto_process_minute ||= 0
    self.waiver_auto_process_time_zone ||= WAIVER_AUTO_PROCESS_DEFAULT_TIME_ZONE
    self.auto_finalize_period = false if auto_finalize_period.nil?
    self.period_auto_finalize_with_auto_score = true if period_auto_finalize_with_auto_score.nil?
    self.period_auto_finalize_with_nfl_sync = false if period_auto_finalize_with_nfl_sync.nil?
    self.period_auto_finalize_sync_provider_key ||= "file"
    self.period_auto_finalize_day_of_week ||= 3
    self.period_auto_finalize_hour ||= 2
    self.period_auto_finalize_minute ||= 0
    self.period_auto_finalize_time_zone ||= PERIOD_AUTO_FINALIZE_DEFAULT_TIME_ZONE
    self.passing_yards_per_point ||= 25
    self.passing_td_points ||= 4
    self.interception_points ||= -2
    self.rushing_yards_per_point ||= 10
    self.rushing_td_points ||= 6
    self.reception_points ||= 1
    self.receiving_yards_per_point ||= 10
    self.receiving_td_points ||= 6
    self.fumble_lost_points ||= -2
    self.lineup_lock ||= "per_game_kickoff"
    self.current_period_label ||= competition_phase_nfl_playoffs? ? PLAYOFF_ROUNDS.first : "Week 1"
  end

  def scheduled_waiver_auto_process_at_for_week(at:)
    anchor = at.in_time_zone(waiver_time_zone)
    days_delta = waiver_auto_process_day_of_week - anchor.wday
    target_date = anchor.to_date + days_delta
    anchor.change(
      year: target_date.year,
      month: target_date.month,
      day: target_date.day,
      hour: waiver_auto_process_hour,
      min: waiver_auto_process_minute,
      sec: 0
    )
  end

  def waiver_time_zone
    ActiveSupport::TimeZone[waiver_auto_process_time_zone] || Time.zone
  end

  def waiver_auto_process_time_zone_supported
    return if ActiveSupport::TimeZone[waiver_auto_process_time_zone].present?

    errors.add(:waiver_auto_process_time_zone, "is not supported")
  end

  def scheduled_period_auto_finalize_at_for_week(at:)
    anchor = at.in_time_zone(period_auto_finalize_time_zone_value)
    days_delta = period_auto_finalize_day_of_week - anchor.wday
    target_date = anchor.to_date + days_delta
    anchor.change(
      year: target_date.year,
      month: target_date.month,
      day: target_date.day,
      hour: period_auto_finalize_hour,
      min: period_auto_finalize_minute,
      sec: 0
    )
  end

  def period_auto_finalize_time_zone_value
    ActiveSupport::TimeZone[period_auto_finalize_time_zone] || Time.zone
  end

  def period_auto_finalize_time_zone_supported
    return if ActiveSupport::TimeZone[period_auto_finalize_time_zone].present?

    errors.add(:period_auto_finalize_time_zone, "is not supported")
  end
end
