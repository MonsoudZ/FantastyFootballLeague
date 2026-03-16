module Drafts
  class ReorderQueuedPlayers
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

    def initialize(draft:, fantasy_team:, ordered_entry_ids:)
      @draft = draft
      @fantasy_team = fantasy_team
      @ordered_entry_ids = ordered_entry_ids
    end

    def call
      return failure("Draft is not active.") unless draft.status_active?
      return failure("Auto-pick queues are only available for snake and linear drafts.") unless draft.pick_based_draft?
      return failure("Team is not part of this draft.") unless draft.draft_slots.exists?(fantasy_team_id: fantasy_team.id)

      existing_entry_ids = queue_entries.pluck(:id)
      return failure("No queue entries are available to reorder.") if existing_entry_ids.empty?

      normalized_ids = normalize_ordered_entry_ids
      return failure("Queue order was invalid.") if normalized_ids.empty?
      return failure("Queue order was invalid.") unless normalized_ids.sort == existing_entry_ids.sort

      AutoPickQueueEntry.reorder_team!(
        draft_id: draft.id,
        fantasy_team_id: fantasy_team.id,
        ordered_entry_ids: normalized_ids
      )

      success("Saved auto-pick queue order for #{fantasy_team.name}.")
    end

    private

    attr_reader :draft, :fantasy_team, :ordered_entry_ids

    def queue_entries
      draft.auto_pick_queue_entries.where(fantasy_team:)
    end

    def normalize_ordered_entry_ids
      Array(ordered_entry_ids).filter_map do |entry_id|
        value = entry_id.to_i
        value.positive? ? value : nil
      end
    end

    def success(message)
      Result.new(success: true, message:)
    end

    def failure(message)
      Result.new(success: false, message:)
    end
  end
end
