module Drafts
  class RemoveQueuedPlayer
    class Result
      attr_reader :message

      def initialize(success:, message:)
        @success = success
        @message = message
      end

      def success?
        @success
      end
    end

    def initialize(queue_entry:)
      @queue_entry = queue_entry
    end

    def call
      return failure("Queue entry was not found.") if queue_entry.blank?

      team_name = queue_entry.fantasy_team.name
      player_name = queue_entry.player.full_name
      draft_id = queue_entry.draft_id
      fantasy_team_id = queue_entry.fantasy_team_id

      queue_entry.destroy!
      AutoPickQueueEntry.resequence_team!(draft_id:, fantasy_team_id:)

      success("Removed #{player_name} from #{team_name}'s auto-pick queue.")
    rescue ActiveRecord::RecordInvalid => error
      failure(error.record.errors.full_messages.to_sentence)
    rescue ActiveRecord::RecordNotDestroyed => error
      failure(error.record.errors.full_messages.to_sentence)
    end

    private

    attr_reader :queue_entry

    def success(message)
      Result.new(success: true, message:)
    end

    def failure(message)
      Result.new(success: false, message:)
    end
  end
end
