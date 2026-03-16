module Nfl
  class ImportWeek
    class Result
      attr_reader :message, :warnings, :imported_games_count, :imported_stat_lines_count

      def initialize(success:, message:, warnings: [], imported_games_count: 0, imported_stat_lines_count: 0)
        @success = success
        @message = message
        @warnings = warnings
        @imported_games_count = imported_games_count
        @imported_stat_lines_count = imported_stat_lines_count
      end

      def success?
        @success
      end
    end

    def initialize(season_year:, week_label:, client:)
      @season_year = season_year
      @week_label = week_label
      @client = client
    end

    def call
      payload = client.fetch_week(season_year:, week_label:)
      games_payload = extract_games(payload)
      warnings = []
      imported_stat_lines_count = 0

      ActiveRecord::Base.transaction do
        games_payload.each do |raw_game|
          game_data = symbolize(raw_game)
          game = upsert_game!(game_data)
          imported_stat_lines_count += upsert_stats_for_game!(game:, game_data:, warnings:)
        end
      end

      success(
        "Imported #{games_payload.length} game #{'entry'.pluralize(games_payload.length)} and #{imported_stat_lines_count} player stat line #{'entry'.pluralize(imported_stat_lines_count)}.",
        warnings: warnings,
        imported_games_count: games_payload.length,
        imported_stat_lines_count: imported_stat_lines_count
      )
    rescue KeyError => error
      failure("Invalid NFL payload: missing #{error.message}")
    rescue ActiveRecord::RecordInvalid => error
      failure(error.record.errors.full_messages.to_sentence)
    rescue ArgumentError => error
      failure(error.message)
    end

    private

    attr_reader :season_year, :week_label, :client

    def extract_games(payload)
      hash_payload = symbolize(payload)
      Array(hash_payload.fetch(:games))
    end

    def upsert_game!(game_data)
      game = NflGame.find_or_initialize_by(external_game_id: fetch_required_string(game_data, :external_game_id))
      game.assign_attributes(
        season_year: game_data.fetch(:season_year, season_year),
        week_label: fetch_required_string(game_data, :week_label, week_label),
        starts_at: parse_time!(game_data.fetch(:starts_at)),
        status: normalize_game_status(game_data.fetch(:status, "scheduled")),
        away_team_code: fetch_required_string(game_data, :away_team_code),
        home_team_code: fetch_required_string(game_data, :home_team_code),
        away_score: normalize_integer(game_data[:away_score]),
        home_score: normalize_integer(game_data[:home_score]),
        source_payload: game_data
      )
      game.save!
      game
    end

    def upsert_stats_for_game!(game:, game_data:, warnings:)
      stats_payload = Array(game_data[:player_stats] || game_data[:stats])

      stats_payload.count do |raw_stat|
        stat_data = symbolize(raw_stat)
        upsert_stat_line!(game:, stat_data:, warnings:)
        true
      end
    end

    def upsert_stat_line!(game:, stat_data:, warnings:)
      external_player_id = fetch_required_string(stat_data, :external_player_id)
      team_code = fetch_required_string(stat_data, :team_code).upcase
      position = fetch_required_string(stat_data, :position).upcase
      full_name = fetch_required_string(stat_data, :full_name)
      player = resolve_player(external_player_id:, full_name:, team_code:, position:)

      warnings << "Unmatched player #{full_name} (#{external_player_id}) for #{game.external_game_id}." if player.nil?

      if player
        player.external_player_id = external_player_id if player.external_player_id.blank?
        player.kickoff_at = game.starts_at
        player.save! if player.changed?
      end

      stat_line = game.player_stat_lines.find_or_initialize_by(external_player_id: external_player_id)
      stat_line.assign_attributes(
        player: player,
        team_code: team_code,
        position: position,
        passing_yards: normalize_integer(stat_data[:passing_yards]),
        passing_tds: normalize_integer(stat_data[:passing_tds]),
        interceptions: normalize_integer(stat_data[:interceptions]),
        rushing_yards: normalize_integer(stat_data[:rushing_yards]),
        rushing_tds: normalize_integer(stat_data[:rushing_tds]),
        receptions: normalize_integer(stat_data[:receptions]),
        receiving_yards: normalize_integer(stat_data[:receiving_yards]),
        receiving_tds: normalize_integer(stat_data[:receiving_tds]),
        fumbles_lost: normalize_integer(stat_data[:fumbles_lost]),
        fantasy_points: normalize_decimal(stat_data[:fantasy_points]),
        source_payload: stat_data
      )
      stat_line.save!
    end

    def resolve_player(external_player_id:, full_name:, team_code:, position:)
      Player.find_by(external_player_id: external_player_id) ||
        Player.find_by(full_name: full_name, nfl_team: team_code, position: position)
    end

    def normalize_game_status(status_value)
      normalized = status_value.to_s.strip.downcase
      return :scheduled if normalized.blank?

      case normalized
      when "scheduled", "pre"
        :scheduled
      when "live", "in_progress"
        :live
      when "final", "closed"
        :final
      when "postponed"
        :postponed
      when "canceled", "cancelled"
        :canceled
      else
        :scheduled
      end
    end

    def fetch_required_string(data, key, fallback_value = nil)
      value = data.key?(key) ? data[key] : fallback_value
      string_value = value.to_s.strip
      raise KeyError, key if string_value.blank?

      string_value
    end

    def parse_time!(value)
      return value if value.is_a?(Time) || value.is_a?(ActiveSupport::TimeWithZone)

      Time.zone.parse(value.to_s) || raise(ArgumentError, "Unable to parse time value: #{value.inspect}")
    end

    def normalize_integer(value)
      return 0 if value.nil?

      value.to_i
    end

    def normalize_decimal(value)
      return nil if value.nil? || value.to_s.strip.empty?

      BigDecimal(value.to_s)
    end

    def symbolize(value)
      return value.to_h.deep_symbolize_keys if value.respond_to?(:to_h)

      {}
    end

    def success(message, warnings:, imported_games_count:, imported_stat_lines_count:)
      Result.new(
        success: true,
        message: message,
        warnings: warnings,
        imported_games_count: imported_games_count,
        imported_stat_lines_count: imported_stat_lines_count
      )
    end

    def failure(message)
      Result.new(success: false, message: message)
    end
  end
end
