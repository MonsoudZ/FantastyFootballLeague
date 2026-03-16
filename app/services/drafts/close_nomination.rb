module Drafts
  class CloseNomination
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

    def initialize(nomination:, closed_by:)
      @nomination = nomination
      @closed_by = closed_by
    end

    def call
      return failure("Nomination is not open.") unless nomination.status_open?
      return failure("Draft is not active.") unless draft.status_active?

      winning_team, winning_bid = winner_details
      remaining_budget = draft.remaining_budget_for(winning_team)
      if winning_bid > remaining_budget
        return failure("#{winning_team.name} only has $#{remaining_budget} remaining.")
      end

      slot = winning_team.next_open_slot_for(player.position)
      return failure("No open roster slot available for #{player.position}.") if slot.blank?

      pick = nil
      League.transaction do
        nomination.update!(
          status: :closed,
          winning_fantasy_team: winning_team,
          winning_bid: winning_bid,
          closed_at: Time.current
        )

        pick = draft.draft_picks.create!(
          fantasy_team: winning_team,
          player: player,
          made_by: closed_by,
          pick_number: draft.next_pick_number,
          round_number: draft.current_round_number,
          slot_number: winner_slot_number(winning_team),
          acquisition_mode: :auction_win,
          bid_amount: winning_bid
        )

        draft.league.roster_spots.create!(
          fantasy_team: winning_team,
          player: player,
          added_by: closed_by,
          slot: slot
        )
        draft.league.league_transactions.create!(
          fantasy_team: winning_team,
          player: player,
          performed_by: closed_by,
          transaction_type: :add_player
        )
        draft.complete_if_done!
        draft.clear_nomination_deadline!
      end

      success("#{winning_team.name} won #{player.full_name} for $#{winning_bid}.", pick:)
    rescue ActiveRecord::RecordInvalid => error
      failure(error.record.errors.full_messages.to_sentence)
    end

    private

    attr_reader :nomination, :closed_by

    delegate :draft, :player, to: :nomination

    def winner_details
      highest_bid = nomination.highest_bid
      if highest_bid.present?
        [ highest_bid.fantasy_team, highest_bid.bid_amount ]
      else
        [ nomination.nominated_by_team, 1 ]
      end
    end

    def winner_slot_number(team)
      draft.draft_slots.find_by!(fantasy_team_id: team.id).slot_number
    end

    def success(message, pick:)
      Result.new(success: true, message:, pick:)
    end

    def failure(message)
      Result.new(success: false, message:)
    end
  end
end
