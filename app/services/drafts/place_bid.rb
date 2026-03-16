module Drafts
  class PlaceBid
    class Result
      attr_reader :message, :bid

      def initialize(success:, message:, bid: nil)
        @success = success
        @message = message
        @bid = bid
      end

      def success?
        @success
      end
    end

    def initialize(nomination:, fantasy_team:, bid_amount:, placed_by:)
      @nomination = nomination
      @fantasy_team = fantasy_team
      @bid_amount = bid_amount
      @placed_by = placed_by
    end

    def call
      return failure("Nomination is not open.") unless nomination.status_open?

      amount = Integer(bid_amount, exception: false)
      return failure("Bid amount must be greater than zero.") if amount.to_i <= 0

      highest = nomination.highest_bid_amount
      return failure("Bid must be greater than current high bid (#{highest}).") if amount <= highest

      remaining_budget = nomination.draft.remaining_budget_for(fantasy_team)
      return failure("Bid exceeds remaining budget (#{remaining_budget}).") if amount > remaining_budget

      bid = nomination.auction_bids.create!(
        fantasy_team: fantasy_team,
        placed_by: placed_by,
        bid_amount: amount
      )

      success("#{fantasy_team.name} bid $#{amount}.", bid:)
    rescue ActiveRecord::RecordInvalid => error
      failure(error.record.errors.full_messages.to_sentence)
    end

    private

    attr_reader :nomination, :fantasy_team, :bid_amount, :placed_by

    def success(message, bid:)
      Result.new(success: true, message:, bid:)
    end

    def failure(message)
      Result.new(success: false, message:)
    end
  end
end
