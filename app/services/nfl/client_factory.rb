module Nfl
  class ClientFactory
    PROVIDERS = {
      "file" => -> { Providers::FileClient.new(path_template: ENV.fetch("NFL_FILE_PATH_TEMPLATE", "tmp/nfl/%{season_year}_%{week_slug}.json")) },
      "http_json" => lambda {
        Providers::HttpJsonClient.new(
          endpoint_template: ENV.fetch("NFL_HTTP_ENDPOINT_TEMPLATE"),
          api_key: ENV["NFL_HTTP_API_KEY"]
        )
      }
    }.freeze

    def self.build(provider_key: ENV.fetch("NFL_PROVIDER", "file"))
      provider_key = provider_key.to_s.strip
      provider_builder = PROVIDERS[provider_key]
      raise ArgumentError, "Unsupported NFL provider: #{provider_key}" unless provider_builder

      provider_builder.call
    end
  end
end
