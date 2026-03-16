module Waivers
  class AutoProcessJob < ApplicationJob
    queue_as :default

    def perform
      now = Time.current
      League.where(auto_process_waivers: true).find_each do |league|
        next unless league.waiver_auto_process_due?(at: now)

        process_league!(league, now:)
      end
    end

    private

    def process_league!(league, now:)
      processor = processor_for(league)
      if processor.nil?
        league.update!(
          waiver_last_auto_processed_at: now,
          waiver_last_auto_process_success: false,
          waiver_last_auto_process_message: "Auto-process failed: no available league member to record transactions."
        )
        return
      end

      result = Waivers::ProcessPendingClaims.new(league:, processed_by: processor).call
      league.update!(
        waiver_last_auto_processed_at: now,
        waiver_last_auto_process_success: result.success?,
        waiver_last_auto_process_message: result.message
      )
    rescue ActiveRecord::RecordInvalid => error
      league.update!(
        waiver_last_auto_processed_at: now,
        waiver_last_auto_process_success: false,
        waiver_last_auto_process_message: "Auto-process failed: #{error.record.errors.full_messages.to_sentence}"
      )
    end

    def processor_for(league)
      league.league_memberships.role_commissioner.includes(:user).first&.user || league.users.first
    end
  end
end
