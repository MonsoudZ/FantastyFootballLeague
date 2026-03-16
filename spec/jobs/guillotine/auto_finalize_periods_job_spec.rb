require "rails_helper"

RSpec.describe Guillotine::AutoFinalizePeriodsJob, type: :job do
  fixtures :all

  describe "#perform" do
    let(:league) { leagues(:one) }
    let(:commissioner) { users(:one) }

    it "processes due leagues and stores automation result" do
      configure_period_automation_schedule(league: league, scheduled_at: 10.minutes.ago)
      stub_finalize_result(league: league, performed_by: commissioner)

      described_class.perform_now

      expect_service_called_for(league: league, performed_by: commissioner)
      expect_successful_auto_finalize_state(league.reload)
    end

    it "skips leagues when cadence is not due yet" do
      configure_period_automation_schedule(league: league, scheduled_at: 10.minutes.from_now)
      allow(Guillotine::AutoFinalizePeriod).to receive(:new)

      described_class.perform_now

      expect(Guillotine::AutoFinalizePeriod).not_to have_received(:new)
    end

    it "records failure when no member exists to process transactions" do
      scheduled = 10.minutes.ago
      orphan_league = League.create!(
        name: "Automation Orphan",
        auto_finalize_period: true,
        period_auto_finalize_day_of_week: scheduled.wday,
        period_auto_finalize_hour: scheduled.hour,
        period_auto_finalize_minute: scheduled.min,
        period_auto_finalize_time_zone: Time.zone.name
      )

      described_class.perform_now

      orphan_league.reload
      expect(orphan_league.period_last_auto_finalize_success).to be(false)
      expect(orphan_league.period_last_auto_finalize_message).to include("no available league member")
    end

    def stub_finalize_result(league:, performed_by:)
      result = instance_double(
        Guillotine::AutoFinalizePeriod::Result,
        success?: true,
        message: "Finalized Week 1."
      )
      service = instance_double(Guillotine::AutoFinalizePeriod, call: result)
      allow(Guillotine::AutoFinalizePeriod).to receive(:new).with(
        league: league,
        performed_by: performed_by,
        at: an_instance_of(ActiveSupport::TimeWithZone)
      ).and_return(service)
    end

    def configure_period_automation_schedule(league:, scheduled_at:)
      league.update!(
        auto_finalize_period: true,
        period_auto_finalize_day_of_week: scheduled_at.wday,
        period_auto_finalize_hour: scheduled_at.hour,
        period_auto_finalize_minute: scheduled_at.min,
        period_auto_finalize_time_zone: Time.zone.name,
        period_last_auto_finalized_at: nil
      )
    end

    def expect_service_called_for(league:, performed_by:)
      expect(Guillotine::AutoFinalizePeriod).to have_received(:new).with(
        league: league,
        performed_by: performed_by,
        at: an_instance_of(ActiveSupport::TimeWithZone)
      )
    end

    def expect_successful_auto_finalize_state(league)
      expect(league.period_last_auto_finalized_at).to be_present
      expect(league.period_last_auto_finalize_success).to be(true)
      expect(league.period_last_auto_finalize_message).to eq("Finalized Week 1.")
    end
  end
end
