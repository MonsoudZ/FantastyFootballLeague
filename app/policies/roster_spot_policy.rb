class RosterSpotPolicy < ApplicationPolicy
  def update?
    return false unless user
    return false unless record.league.member?(user)
    return false if record.fantasy_team.eliminated?

    record.league.commissioner?(user) || record.fantasy_team.user_id == user.id
  end
end
