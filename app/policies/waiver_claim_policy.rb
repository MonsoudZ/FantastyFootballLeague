class WaiverClaimPolicy < ApplicationPolicy
  def create?
    return false unless user
    return false unless record.league.member?(user)
    return false if record.fantasy_team.blank? || record.fantasy_team.eliminated?
    return false unless record.fantasy_team.league_id == record.league_id

    record.league.commissioner?(user) || record.fantasy_team.user_id == user.id
  end

  def destroy?
    return false unless user
    return false unless record.status_pending?
    return false unless record.league.member?(user)

    record.league.commissioner?(user) || record.submitted_by_id == user.id
  end
end
