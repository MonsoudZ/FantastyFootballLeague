module Drafts
  class EnforceClockJob < ApplicationJob
    queue_as :default

    def perform(draft_id:, expected_deadline_at:)
      draft = Draft.find_by(id: draft_id)
      return if draft.blank? || !draft.status_active?

      expected_deadline = parse_deadline(expected_deadline_at)
      return if expected_deadline.blank?

      current_deadline = draft.next_clock_deadline_at
      return if current_deadline.blank?
      return unless same_deadline?(current_deadline, expected_deadline)
      return if Time.current < current_deadline

      if draft.pick_based_draft? && same_deadline?(current_deadline, draft.active_pick_deadline_at)
        result = Drafts::AutoPick.new(draft: draft).call
        draft.clear_pick_deadline! unless result.success?
      elsif draft.draft_type_auction? && same_deadline?(current_deadline, draft.active_nomination_deadline_at)
        nomination = draft.open_nomination
        if nomination.present?
          result = Drafts::CloseNomination.new(nomination: nomination, closed_by: closer_for(draft)).call
          draft.clear_nomination_deadline! unless result.success?
        else
          draft.clear_nomination_deadline!
        end
      end
    end

    private

    def parse_deadline(value)
      return if value.blank?

      Time.zone.parse(value.to_s)
    end

    def same_deadline?(left, right)
      left.present? && right.present? && (left.to_f - right.to_f).abs <= 1.0
    end

    def closer_for(draft)
      draft.started_by || draft.league.league_memberships.role_commissioner.includes(:user).first&.user || draft.league.users.first
    end
  end
end
