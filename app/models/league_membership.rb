class LeagueMembership < ApplicationRecord
  belongs_to :user
  belongs_to :league

  enum :role, { commissioner: 0, member: 1 }, prefix: true

  validates :role, presence: true
  validates :user_id, uniqueness: { scope: :league_id }
end
