require "rails_helper"

RSpec.describe Nfl::ClientFactory do
  describe ".build" do
    it "builds a file client" do
      client = described_class.build(provider_key: "file")

      expect(client).to be_a(Nfl::Providers::FileClient)
    end

    it "raises for unsupported providers" do
      expect do
        described_class.build(provider_key: "unknown-provider")
      end.to raise_error(ArgumentError, "Unsupported NFL provider: unknown-provider")
    end
  end
end
