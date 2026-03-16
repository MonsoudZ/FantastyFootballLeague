class RosterSpot < ApplicationRecord
  SLOT_CAPS = {
    qb: 1,
    rb: 2,
    wr: 2,
    te: 1,
    flex: 1,
    k: 1,
    dst: 1,
    bench: 8
  }.freeze
  SLOT_POSITIONS = {
    qb: [ "QB" ],
    rb: [ "RB" ],
    wr: [ "WR" ],
    te: [ "TE" ],
    flex: [ "RB", "WR", "TE" ],
    k: [ "K" ],
    dst: [ "DST" ],
    bench: Player::POSITIONS
  }.freeze

  belongs_to :league
  belongs_to :fantasy_team
  belongs_to :player
  belongs_to :added_by, class_name: "User"

  enum :slot, { qb: 0, rb: 1, wr: 2, te: 3, flex: 4, k: 5, dst: 6, bench: 7 }, prefix: true

  validates :slot, presence: true
  validates :player_id, uniqueness: { scope: :league_id }
  validate :team_belongs_to_league
  validate :slot_position_compatible
  validate :slot_capacity_available

  def self.compatible_slots_for(position)
    SLOT_POSITIONS.filter_map { |slot_name, allowed_positions| slot_name if allowed_positions.include?(position) }
  end

  def self.preferred_slots_for(position)
    case position
    when "QB"
      %i[qb bench]
    when "RB"
      %i[rb flex bench]
    when "WR"
      %i[wr flex bench]
    when "TE"
      %i[te flex bench]
    when "K"
      %i[k bench]
    when "DST"
      %i[dst bench]
    else
      %i[bench]
    end
  end

  def self.slot_options
    slots.keys.map { |value| [ value.upcase, value ] }
  end

  private

  def team_belongs_to_league
    return if fantasy_team.blank? || league.blank?
    return if fantasy_team.league_id == league_id

    errors.add(:fantasy_team, "must belong to this league")
  end

  def slot_position_compatible
    return if slot.blank? || player.blank?
    return if SLOT_POSITIONS.fetch(slot.to_sym).include?(player.position)

    errors.add(:slot, "is not valid for #{player.position}")
  end

  def slot_capacity_available
    return if slot.blank? || fantasy_team.blank?

    existing_count = fantasy_team.roster_spots.where(slot: self.class.slots[slot]).where.not(id: id).count
    return if existing_count < SLOT_CAPS.fetch(slot.to_sym)

    errors.add(:slot, "is full for #{slot.upcase}")
  end
end
