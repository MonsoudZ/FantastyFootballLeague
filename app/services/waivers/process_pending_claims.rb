module Waivers
  class ProcessPendingClaims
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

    def initialize(league:, processed_by:)
      @league = league
      @processed_by = processed_by
    end

    def call
      if league.lineup_lock == "full_round_lock" && league.lineup_locked_for?
        return failure(league.lineup_lock_reason_for || "Lineups are currently locked.")
      end

      claims = league.waiver_claims.ready_to_process.includes(:fantasy_team, :player).order(:created_at).to_a
      return success("No waiver claims are ready to process.") if claims.empty?

      awarded_count = 0
      closed_count = 0

      League.transaction do
        claims.group_by(&:player_id).each_value do |player_claims|
          if player_unavailable?(player_claims.first.player_id)
            closed_count += mark_lost(player_claims)
            next
          end

          eligible_claims = eligible_claims_for(player_claims)
          if eligible_claims.empty?
            closed_count += mark_lost(player_claims)
            next
          end

          winner_claim, assigned_slot = winner_for(eligible_claims)
          loser_claims = player_claims - [ winner_claim ]

          league.roster_spots.create!(
            fantasy_team: winner_claim.fantasy_team,
            player: winner_claim.player,
            added_by: winner_claim.submitted_by,
            slot: assigned_slot
          )
          league.league_transactions.create!(
            fantasy_team: winner_claim.fantasy_team,
            player: winner_claim.player,
            performed_by: processed_by,
            transaction_type: :add_player
          )
          apply_post_win_updates!(winner_claim)
          winner_claim.update!(status: :won, processed_at: Time.current)

          awarded_count += 1
          closed_count += 1
          closed_count += mark_lost(loser_claims)
        end
      end

      success("Processed #{closed_count} claim #{'entry'.pluralize(closed_count)}. Awarded #{awarded_count} player #{'entry'.pluralize(awarded_count)}.")
    rescue ActiveRecord::RecordInvalid => error
      failure(error.record.errors.full_messages.to_sentence)
    end

    private

    attr_reader :league, :processed_by

    def mark_lost(claims)
      return 0 if claims.empty?

      claims.each { |claim| claim.update!(status: :lost, processed_at: Time.current) }
      claims.size
    end

    def winner_for(claims_with_slots)
      ordered_claims = claims_with_slots.sort_by do |claim, _slot|
        ranking_for(claim)
      end

      ordered_claims.first
    end

    def ranking_for(claim)
      if league.waiver_claim_mode_faab?
        [
          -claim.bid_amount.to_i,
          claim.created_at,
          claim.fantasy_team.waiver_priority_position,
          claim.fantasy_team.name.downcase
        ]
      else
        [
          claim.fantasy_team.waiver_priority_position,
          claim.created_at,
          claim.fantasy_team.name.downcase
        ]
      end
    end

    def eligible_claims_for(player_claims)
      player_claims.filter_map do |claim|
        next if claim.fantasy_team.eliminated?

        open_slot = claim.fantasy_team.next_open_slot_for(claim.player.position)
        next if open_slot.blank?
        next if league.lineup_locked_for?(player: claim.player)
        next if league.waiver_claim_mode_faab? && claim.bid_amount.to_i > claim.fantasy_team.faab_balance

        [ claim, open_slot ]
      end
    end

    def apply_post_win_updates!(winner)
      if league.waiver_claim_mode_faab?
        winner.fantasy_team.update!(faab_balance: winner.fantasy_team.faab_balance - winner.bid_amount.to_i)
      else
        move_team_to_end_of_priority!(winner.fantasy_team)
      end
    end

    def move_team_to_end_of_priority!(team)
      next_priority = league.fantasy_teams.maximum(:waiver_priority_position).to_i + 1
      team.update!(waiver_priority_position: next_priority)
    end

    def player_unavailable?(player_id)
      league.roster_spots.exists?(player_id:)
    end

    def success(message)
      Result.new(success: true, message: message)
    end

    def failure(message)
      Result.new(success: false, message:)
    end
  end
end
