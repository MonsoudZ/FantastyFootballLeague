class DraftSlot < ApplicationRecord
  belongs_to :draft, touch: true
  belongs_to :fantasy_team

  validates :slot_number, numericality: { only_integer: true, greater_than_or_equal_to: 1 }
  validates :slot_number, uniqueness: { scope: :draft_id }
  validates :fantasy_team_id, uniqueness: { scope: :draft_id }

  validate :team_belongs_to_draft_league

  private

  def team_belongs_to_draft_league
    return if draft.blank? || fantasy_team.blank?
    return if draft.league_id == fantasy_team.league_id

    errors.add(:fantasy_team, "must belong to the draft league")
  end
end
