class LeagueInvite < ApplicationRecord
  belongs_to :league
  belongs_to :inviter, class_name: "User"
  belongs_to :accepted_by, class_name: "User", optional: true

  enum :status, { pending: 0, accepted: 1, revoked: 2 }, prefix: true

  scope :active, -> { status_pending.where("expires_at > ?", Time.current) }

  before_validation :normalize_email
  before_validation :set_token, on: :create
  before_validation :set_expires_at, on: :create

  validates :email, presence: true, format: { with: URI::MailTo::EMAIL_REGEXP }
  validates :token, presence: true, uniqueness: true
  validate :one_pending_invite_per_email, on: :create

  def to_param
    token
  end

  def expired?
    expires_at <= Time.current
  end

  def acceptable?
    status_pending? && !expired?
  end

  def invited_email_match?(candidate_email)
    email.casecmp?(candidate_email.to_s.strip)
  end

  def accept!(user)
    raise ArgumentError, "Invite is no longer active." unless acceptable?
    raise ArgumentError, "Invite email does not match current user." unless invited_email_match?(user.email)

    transaction do
      league.league_memberships.find_or_create_by!(user: user) do |membership|
        membership.role = :member
      end

      update!(
        status: :accepted,
        accepted_at: Time.current,
        accepted_by: user
      )
    end
  end

  private

  def normalize_email
    self.email = email.to_s.strip.downcase
  end

  def set_token
    self.token ||= SecureRandom.hex(16)
  end

  def set_expires_at
    self.expires_at ||= 7.days.from_now
  end

  def one_pending_invite_per_email
    return if league.blank? || email.blank?

    existing_invite = league.league_invites
      .status_pending
      .where("expires_at > ?", Time.current)
      .where("lower(email) = ?", email.downcase)
      .exists?
    return unless existing_invite

    errors.add(:email, "already has a pending invite")
  end
end
