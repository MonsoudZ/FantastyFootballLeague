module Drafts
  class AutoPick
    class Result
      attr_reader :message, :pick

      def initialize(success:, message:, pick: nil)
        @success = success
        @message = message
        @pick = pick
      end

      def success?
        @success
      end
    end

    POSITION_PRIORITY = %w[RB WR QB TE K DST].freeze

    def initialize(draft:)
      @draft = draft
    end

    def call
      return failure("Draft is not active.") unless draft.status_active?
      return failure("Auto-pick is only available for snake and linear drafts.") unless draft.pick_based_draft?

      team = draft.on_clock_fantasy_team
      return failure("No team is currently on the clock.") if team.blank?

      queued_player = next_queued_player_for(team)
      player = queued_player || next_ranked_player_for(team)
      return failure("No eligible players are available for auto-pick.") if player.blank?

      picker = picker_for(team)
      return failure("No user is available to record this auto-pick.") if picker.blank?

      make_pick_result = Drafts::MakePick.new(
        draft: draft,
        fantasy_team: team,
        player: player,
        made_by: picker
      ).call

      if make_pick_result.success?
        message_prefix = queued_player.present? ? "Auto-pick queue" : "Auto-pick"
        success("#{message_prefix}: #{make_pick_result.message}", pick: make_pick_result.pick)
      else
        failure("Auto-pick failed: #{make_pick_result.message}")
      end
    end

    private

    attr_reader :draft

    def next_queued_player_for(team)
      queue_entries = draft.auto_pick_queue_entries.for_team(team).ordered.includes(:player)
      return if queue_entries.blank?

      stale_entry_ids = []
      selected_player = nil

      queue_entries.each do |entry|
        player = entry.player

        if player_ineligible_for_queue?(team:, player:)
          stale_entry_ids << entry.id
          next
        end

        selected_player = player
        break
      end

      cleanup_stale_queue_entries!(stale_entry_ids:, team:)
      selected_player
    end

    def next_ranked_player_for(team)
      drafted_ids = draft.draft_picks.select(:player_id)
      candidates = draft.league.available_players.where.not(id: drafted_ids).to_a
      eligible_candidates = candidates.select { |player| team.next_open_slot_for(player.position).present? }

      eligible_candidates.min_by do |player|
        [ position_priority_index(player.position), player.full_name.downcase ]
      end
    end

    def player_ineligible_for_queue?(team:, player:)
      !draft.league.available_players.exists?(id: player.id) || team.next_open_slot_for(player.position).blank?
    end

    def cleanup_stale_queue_entries!(stale_entry_ids:, team:)
      return if stale_entry_ids.empty?

      AutoPickQueueEntry.where(id: stale_entry_ids).delete_all
      AutoPickQueueEntry.resequence_team!(draft_id: draft.id, fantasy_team_id: team.id)
    end

    def position_priority_index(position)
      POSITION_PRIORITY.index(position) || POSITION_PRIORITY.length
    end

    def picker_for(team)
      team.user || draft.started_by || draft.league.league_memberships.role_commissioner.includes(:user).first&.user || draft.league.users.first
    end

    def success(message, pick:)
      Result.new(success: true, message:, pick:)
    end

    def failure(message)
      Result.new(success: false, message:)
    end
  end
end
