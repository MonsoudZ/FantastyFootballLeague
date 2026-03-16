require "cgi"
require "json"
require "net/http"

module Nfl
  module Providers
    class HttpJsonClient < BaseClient
      def initialize(endpoint_template:, api_key: nil)
        @endpoint_template = endpoint_template
        @api_key = api_key
      end

      def fetch_week(season_year:, week_label:)
        uri = URI.parse(resolved_endpoint(season_year:, week_label:))
        request = Net::HTTP::Get.new(uri)
        request["Accept"] = "application/json"
        request["Authorization"] = "Bearer #{api_key}" if api_key.present?

        response = Net::HTTP.start(uri.host, uri.port, use_ssl: uri.scheme == "https") do |http|
          http.request(request)
        end

        unless response.is_a?(Net::HTTPSuccess)
          raise ArgumentError, "NFL HTTP provider request failed with #{response.code}: #{response.body.to_s.truncate(200)}"
        end

        JSON.parse(response.body)
      rescue JSON::ParserError => error
        raise ArgumentError, "NFL HTTP provider returned invalid JSON: #{error.message}"
      end

      private

      attr_reader :endpoint_template, :api_key

      def resolved_endpoint(season_year:, week_label:)
        endpoint_template % {
          season_year: season_year,
          week_label: week_label,
          encoded_week_label: CGI.escape(week_label.to_s)
        }
      end
    end
  end
end
