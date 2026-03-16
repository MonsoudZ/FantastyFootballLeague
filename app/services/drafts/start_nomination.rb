module Drafts
  class StartNomination
    class Result
      attr_reader :message, :nomination

      def initialize(success:, message:, nomination: nil)
        @success = success
        @message = message
        @nomination = nomination
      end

      def success?
        @success
      end
    end

    def initialize(draft:, nominating_team:, player:)
      @draft = draft
      @nominating_team = nominating_team
      @player = player
    end

    def call
      return failure("Draft is not active.") unless draft.status_active?
      return failure("Nominations are only available in auction drafts.") unless draft.draft_type_auction?
      return failure("A nomination is already open.") if draft.open_nomination.present?
      return failure("Player has already been drafted.") if drafted_player?

      expected_team = draft.next_nominating_fantasy_team
      if expected_team.present? && expected_team.id != nominating_team.id
        return failure("#{expected_team.name} is next to nominate.")
      end

      nomination = draft.auction_nominations.create!(
        player: player,
        nominated_by_team: nominating_team,
        nomination_number: draft.next_nomination_number,
        status: :open,
        opened_at: Time.current
      )
      draft.schedule_nomination_deadline!(from: nomination.opened_at)

      success("#{nominating_team.name} nominated #{player.full_name}.", nomination:)
    rescue ActiveRecord::RecordInvalid => error
      failure(error.record.errors.full_messages.to_sentence)
    end

    private

    attr_reader :draft, :nominating_team, :player

    def drafted_player?
      draft.draft_picks.exists?(player_id: player.id) || draft.league.roster_spots.exists?(player_id: player.id)
    end

    def success(message, nomination:)
      Result.new(success: true, message:, nomination:)
    end

    def failure(message)
      Result.new(success: false, message:)
    end
  end
end
