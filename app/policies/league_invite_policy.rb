class LeagueInvitePolicy < ApplicationPolicy
  def show?
    return true unless user

    invited_user? || commissioner?
  end

  def accept?
    user.present? && invited_user?
  end

  private

  def invited_user?
    record.invited_email_match?(user&.email)
  end

  def commissioner?
    record.league.commissioner?(user)
  end
end
