class AddSlotToRosterSpots < ActiveRecord::Migration[8.1]
  def change
    add_column :roster_spots, :slot, :integer, null: false, default: 7
    add_index :roster_spots, [ :fantasy_team_id, :slot ]
    add_check_constraint :roster_spots, "slot IN (0, 1, 2, 3, 4, 5, 6, 7)", name: "chk_roster_spots_slot"
  end
end
