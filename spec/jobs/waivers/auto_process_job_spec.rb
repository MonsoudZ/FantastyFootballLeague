require "rails_helper"

RSpec.describe Waivers::AutoProcessJob, type: :job do
  fixtures :all

  describe "#perform" do
    let(:league) { leagues(:one) }
    let(:commissioner) { users(:one) }

    it "processes due leagues and stores automation result" do
      scheduled = 10.minutes.ago
      league.update!(
        auto_process_waivers: true,
        waiver_auto_process_day_of_week: scheduled.wday,
        waiver_auto_process_hour: scheduled.hour,
        waiver_auto_process_minute: scheduled.min,
        waiver_auto_process_time_zone: Time.zone.name,
        waiver_last_auto_processed_at: nil
      )
      stub_processing_result(league: league, processed_by: commissioner)
      described_class.perform_now

      expect(Waivers::ProcessPendingClaims).to have_received(:new).with(league: league, processed_by: commissioner)
      expect_successful_auto_process_state(league.reload)
    end

    it "skips leagues when cadence is not due yet" do
      scheduled = 10.minutes.from_now
      league.update!(
        auto_process_waivers: true,
        waiver_auto_process_day_of_week: scheduled.wday,
        waiver_auto_process_hour: scheduled.hour,
        waiver_auto_process_minute: scheduled.min,
        waiver_auto_process_time_zone: Time.zone.name,
        waiver_last_auto_processed_at: nil
      )
      allow(Waivers::ProcessPendingClaims).to receive(:new)

      described_class.perform_now

      expect(Waivers::ProcessPendingClaims).not_to have_received(:new)
    end

    it "records failure when no member exists to process transactions" do
      scheduled = 10.minutes.ago
      league = League.create!(
        name: "Orphan League",
        auto_process_waivers: true,
        waiver_auto_process_day_of_week: scheduled.wday,
        waiver_auto_process_hour: scheduled.hour,
        waiver_auto_process_minute: scheduled.min,
        waiver_auto_process_time_zone: Time.zone.name
      )

      described_class.perform_now

      league.reload
      expect(league.waiver_last_auto_process_success).to be(false)
      expect(league.waiver_last_auto_process_message).to include("no available league member")
    end

    def stub_processing_result(league:, processed_by:)
      result = instance_double(
        Waivers::ProcessPendingClaims::Result,
        success?: true,
        message: "Processed 2 claim entries. Awarded 1 player entry."
      )
      processor = instance_double(Waivers::ProcessPendingClaims, call: result)
      allow(Waivers::ProcessPendingClaims).to receive(:new).with(league: league, processed_by: processed_by).and_return(processor)
    end

    def expect_successful_auto_process_state(league)
      expect(league.waiver_last_auto_processed_at).to be_present
      expect(league.waiver_last_auto_process_success).to be(true)
      expect(league.waiver_last_auto_process_message).to eq("Processed 2 claim entries. Awarded 1 player entry.")
    end
  end
end
