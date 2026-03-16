module Drafts
  class ReorderQueuedPlayer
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

    def initialize(queue_entry:, direction:)
      @queue_entry = queue_entry
      @direction = direction.to_s
    end

    def call
      return failure("Queue entry was not found.") if queue_entry.blank?
      return failure("Direction must be up or down.") unless direction_supported?

      ordered_entries = AutoPickQueueEntry
        .where(draft_id: queue_entry.draft_id, fantasy_team_id: queue_entry.fantasy_team_id)
        .ordered
        .to_a

      current_index = ordered_entries.index { |entry| entry.id == queue_entry.id }
      return failure("Queue entry is no longer available.") if current_index.blank?

      target_index = next_index(current_index:, size: ordered_entries.size)
      return failure("Queue entry is already at the #{direction == 'up' ? 'top' : 'bottom'}.") if target_index == current_index

      reordered_ids = ordered_entries.map(&:id)
      reordered_ids.delete_at(current_index)
      reordered_ids.insert(target_index, queue_entry.id)

      AutoPickQueueEntry.reorder_team!(
        draft_id: queue_entry.draft_id,
        fantasy_team_id: queue_entry.fantasy_team_id,
        ordered_entry_ids: reordered_ids
      )

      success(
        "Moved #{queue_entry.player.full_name} #{direction} to priority ##{target_index + 1}.",
        queue_entry: queue_entry.reload
      )
    end

    private

    attr_reader :queue_entry, :direction

    def direction_supported?
      direction == "up" || direction == "down"
    end

    def next_index(current_index:, size:)
      if direction == "up"
        [ current_index - 1, 0 ].max
      else
        [ current_index + 1, size - 1 ].min
      end
    end

    def success(message, queue_entry:)
      Result.new(success: true, message:, queue_entry:)
    end

    def failure(message)
      Result.new(success: false, message:)
    end
  end
end
