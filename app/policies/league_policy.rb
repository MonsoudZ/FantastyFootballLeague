class LeaguePolicy < ApplicationPolicy
  def index?
    user.present?
  end

  def show?
    member?
  end

  def create?
    user.present?
  end

  def advance_period?
    manage?
  end

  def sync_nfl_week?
    manage?
  end

  def claim_waivers?
    member?
  end

  def process_waivers?
    manage?
  end

  def manage?
    commissioner?
  end

  class Scope < Scope
    def resolve
      return scope.none unless user

      scope.joins(:league_memberships).where(league_memberships: { user_id: user.id }).distinct
    end
  end

  private

  def member?
    return false unless user

    record.member?(user)
  end

  def commissioner?
    return false unless user

    record.commissioner?(user)
  end
end
