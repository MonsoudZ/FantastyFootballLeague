module Nfl
  module Providers
    class BaseClient
      def fetch_week(season_year:, week_label:)
        raise NotImplementedError, "#{self.class.name} must implement #fetch_week"
      end
    end
  end
end
