module Guillotine
  class AutoFinalizePeriodsJob < ApplicationJob
    queue_as :default

    def perform
      now = Time.current
      League.where(auto_finalize_period: true).find_each do |league|
        next unless league.period_auto_finalize_due?(at: now)

        process_league!(league, now: now)
      end
    end

    private

    def process_league!(league, now:)
      processor = processor_for(league)
      if processor.nil?
        league.update!(
          period_last_auto_finalized_at: now,
          period_last_auto_finalize_success: false,
          period_last_auto_finalize_message: "Period automation failed: no available league member to record transactions."
        )
        return
      end

      result = Guillotine::AutoFinalizePeriod.new(league: league, performed_by: processor, at: now).call
      league.update!(
        period_last_auto_finalized_at: now,
        period_last_auto_finalize_success: result.success?,
        period_last_auto_finalize_message: result.message
      )
    rescue ActiveRecord::RecordInvalid => error
      league.update!(
        period_last_auto_finalized_at: now,
        period_last_auto_finalize_success: false,
        period_last_auto_finalize_message: "Period automation failed: #{error.record.errors.full_messages.to_sentence}"
      )
    end

    def processor_for(league)
      league.league_memberships.role_commissioner.includes(:user).first&.user || league.users.first
    end
  end
end
