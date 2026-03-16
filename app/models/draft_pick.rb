class DraftPick < ApplicationRecord
  belongs_to :draft, touch: true
  belongs_to :fantasy_team
  belongs_to :player
  belongs_to :made_by, class_name: "User"

  enum :acquisition_mode, { draft_pick: 0, auction_win: 1 }, prefix: true

  validates :pick_number, :round_number, :slot_number,
            numericality: { only_integer: true, greater_than_or_equal_to: 1 }
  validates :pick_number, uniqueness: { scope: :draft_id }
  validates :player_id, uniqueness: { scope: :draft_id }
  validates :bid_amount, numericality: { only_integer: true, greater_than_or_equal_to: 0 }, allow_nil: true

  validate :team_belongs_to_draft_league
  validate :made_by_is_league_member
  after_create_commit :remove_player_from_auto_pick_queues

  private

  def team_belongs_to_draft_league
    return if draft.blank? || fantasy_team.blank?
    return if draft.league_id == fantasy_team.league_id

    errors.add(:fantasy_team, "must belong to the draft league")
  end

  def made_by_is_league_member
    return if made_by.blank? || draft.blank?
    return if draft.league.member?(made_by)

    errors.add(:made_by, "must belong to the draft league")
  end

  def remove_player_from_auto_pick_queues
    AutoPickQueueEntry.remove_player_from_draft!(draft_id:, player_id:)
  end
end
