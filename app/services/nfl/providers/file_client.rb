require "json"

module Nfl
  module Providers
    class FileClient < BaseClient
      def initialize(path_template:)
        @path_template = path_template
      end

      def fetch_week(season_year:, week_label:)
        path = resolved_path(season_year:, week_label:)
        raise ArgumentError, "NFL file provider path not found: #{path}" unless File.exist?(path)

        JSON.parse(File.read(path))
      rescue JSON::ParserError => error
        raise ArgumentError, "NFL file provider returned invalid JSON at #{path}: #{error.message}"
      end

      private

      attr_reader :path_template

      def resolved_path(season_year:, week_label:)
        week_label = week_label.to_s
        week_slug = week_label.parameterize(separator: "_")
        expanded = path_template % { season_year:, week_label:, week_slug: }
        expanded.start_with?("/") ? expanded : Rails.root.join(expanded).to_s
      end
    end
  end
end
