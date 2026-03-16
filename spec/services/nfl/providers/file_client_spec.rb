require "rails_helper"

RSpec.describe Nfl::Providers::FileClient do
  describe "#fetch_week" do
    it "reads and parses a week payload from a JSON file" do
      Dir.mktmpdir do |dir|
        path_template = File.join(dir, "%{season_year}_%{week_slug}.json")
        path = File.join(dir, "2026_week_1.json")
        File.write(path, { games: [] }.to_json)

        client = described_class.new(path_template: path_template)
        payload = client.fetch_week(season_year: 2026, week_label: "Week 1")

        expect(payload).to eq("games" => [])
      end
    end

    it "raises when the file does not exist" do
      client = described_class.new(path_template: "tmp/nfl/%{season_year}_%{week_slug}.json")

      expect do
        client.fetch_week(season_year: 2026, week_label: "Week 50")
      end.to raise_error(ArgumentError, /path not found/)
    end
  end
end
