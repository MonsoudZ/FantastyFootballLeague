module Drafts
  class QueuePlayer
    class Result
      attr_reader :message, :queue_entry

      def initialize(success:, message:, queue_entry: nil)
        @success = success
        @message = message
        @queue_entry = queue_entry
      end

      def success?
        @success
      end
    end

    def initialize(draft:, fantasy_team:, player:)
      @draft = draft
      @fantasy_team = fantasy_team
      @player = player
    end

    def call
      return failure("Draft is not active.") unless draft.status_active?
      return failure("Auto-pick queues are only available for snake and linear drafts.") unless draft.pick_based_draft?
      return failure("Team is not part of this draft.") unless draft.draft_slots.exists?(fantasy_team_id: fantasy_team.id)

      queue_entry = draft.auto_pick_queue_entries.create!(
        fantasy_team: fantasy_team,
        player: player
      )

      success(
        "Queued #{player.full_name} for #{fantasy_team.name} at priority ##{queue_entry.queue_position}.",
        queue_entry:
      )
    rescue ActiveRecord::RecordInvalid => error
      failure(error.record.errors.full_messages.to_sentence)
    end

    private

    attr_reader :draft, :fantasy_team, :player

    def success(message, queue_entry:)
      Result.new(success: true, message:, queue_entry:)
    end

    def failure(message)
      Result.new(success: false, message:)
    end
  end
end
