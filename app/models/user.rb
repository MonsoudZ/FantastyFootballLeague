class User < ApplicationRecord
  # Include default devise modules. Others available are:
  # :confirmable, :lockable, :timeoutable, :trackable and :omniauthable
  devise :database_authenticatable, :registerable,
         :recoverable, :rememberable, :validatable

  has_many :league_memberships, dependent: :destroy
  has_many :leagues, through: :league_memberships
  has_many :fantasy_teams, dependent: :restrict_with_error
  has_many :sent_league_invites, class_name: "LeagueInvite", foreign_key: :inviter_id, dependent: :destroy
  has_many :accepted_league_invites, class_name: "LeagueInvite", foreign_key: :accepted_by_id, dependent: :nullify
  has_many :added_roster_spots, class_name: "RosterSpot", foreign_key: :added_by_id, dependent: :restrict_with_error
  has_many :performed_league_transactions, class_name: "LeagueTransaction", foreign_key: :performed_by_id, dependent: :restrict_with_error
  has_many :nfl_import_runs, foreign_key: :performed_by_id, dependent: :restrict_with_error
  has_many :locked_period_score_snapshots, class_name: "PeriodScoreSnapshot", foreign_key: :locked_by_id, dependent: :restrict_with_error
  has_many :waiver_claims, foreign_key: :submitted_by_id, dependent: :restrict_with_error
  has_many :started_drafts, class_name: "Draft", foreign_key: :started_by_id, dependent: :nullify
  has_many :draft_picks, foreign_key: :made_by_id, dependent: :restrict_with_error
  has_many :auction_bids, foreign_key: :placed_by_id, dependent: :restrict_with_error
end
