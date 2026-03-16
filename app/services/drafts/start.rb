module Drafts
  class Start
    class Result
      attr_reader :message, :draft

      def initialize(success:, message:, draft: nil)
        @success = success
        @message = message
        @draft = draft
      end

      def success?
        @success
      end
    end

    def initialize(league:, started_by:)
      @league = league
      @started_by = started_by
    end

    def call
      return failure("An active draft already exists for this league.") if league.drafts.status_active.exists?

      teams = league.fantasy_teams.active.includes(:user).order(:created_at).to_a
      return failure("At least two active teams are required to start a draft.") if teams.size < 2

      ordered_teams = league.draft_randomize_order? ? teams.shuffle : teams
      draft = nil

      League.transaction do
        draft = league.drafts.create!(
          started_by: started_by,
          status: :active,
          draft_type: league.draft_type,
          rounds_count: league.draft_rounds,
          pick_seconds: league.draft_pick_seconds,
          auction_budget: league.auction_budget,
          randomize_order: league.draft_randomize_order,
          third_round_reversal: league.draft_third_round_reversal,
          started_at: Time.current
        )

        ordered_teams.each_with_index do |team, index|
          draft.draft_slots.create!(fantasy_team: team, slot_number: index + 1)
        end

        draft.schedule_pick_deadline! if draft.pick_based_draft?
      end

      success("Draft started with #{ordered_teams.size} teams.", draft:)
    rescue ActiveRecord::RecordInvalid => error
      failure(error.record.errors.full_messages.to_sentence)
    end

    private

    attr_reader :league, :started_by

    def success(message, draft:)
      Result.new(success: true, message:, draft:)
    end

    def failure(message)
      Result.new(success: false, message:)
    end
  end
end
