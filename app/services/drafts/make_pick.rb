module Drafts
  class MakePick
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

    def initialize(draft:, fantasy_team:, player:, made_by:)
      @draft = draft
      @fantasy_team = fantasy_team
      @player = player
      @made_by = made_by
    end

    def call
      return failure("Draft is not active.") unless draft.status_active?
      return failure("Draft picks are only available in snake or linear drafts.") unless draft.pick_based_draft?
      return failure("Team is not on the clock.") unless draft.on_clock_fantasy_team&.id == fantasy_team.id
      return failure("Player has already been drafted.") if drafted_player?

      slot = fantasy_team.next_open_slot_for(player.position)
      return failure("No open roster slot available for #{player.position}.") if slot.blank?

      pick = nil
      League.transaction do
        pick = draft.draft_picks.create!(
          fantasy_team: fantasy_team,
          player: player,
          made_by: made_by,
          pick_number: draft.next_pick_number,
          round_number: draft.current_round_number,
          slot_number: draft.on_clock_slot_number,
          acquisition_mode: :draft_pick
        )

        draft.league.roster_spots.create!(
          fantasy_team: fantasy_team,
          player: player,
          added_by: made_by,
          slot: slot
        )
        draft.league.league_transactions.create!(
          fantasy_team: fantasy_team,
          player: player,
          performed_by: made_by,
          transaction_type: :add_player
        )
        draft.complete_if_done!
        draft.schedule_pick_deadline!
      end

      success("Pick ##{pick.pick_number}: #{fantasy_team.name} selected #{player.full_name}.", pick:)
    rescue ActiveRecord::RecordInvalid => error
      failure(error.record.errors.full_messages.to_sentence)
    end

    private

    attr_reader :draft, :fantasy_team, :player, :made_by

    def drafted_player?
      draft.draft_picks.exists?(player_id: player.id) || draft.league.roster_spots.exists?(player_id: player.id)
    end

    def success(message, pick:)
      Result.new(success: true, message:, pick:)
    end

    def failure(message)
      Result.new(success: false, message:)
    end
  end
end
