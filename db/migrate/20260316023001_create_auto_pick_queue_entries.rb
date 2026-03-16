class CreateAutoPickQueueEntries < ActiveRecord::Migration[8.1]
  def change
    create_table :auto_pick_queue_entries do |t|
      t.references :draft, null: false, foreign_key: true
      t.references :fantasy_team, null: false, foreign_key: true
      t.references :player, null: false, foreign_key: true
      t.integer :queue_position, null: false

      t.timestamps
    end

    add_index :auto_pick_queue_entries, [ :draft_id, :fantasy_team_id, :queue_position ], unique: true, name: "index_auto_pick_queue_entries_on_team_position"
    add_index :auto_pick_queue_entries, [ :draft_id, :fantasy_team_id, :player_id ], unique: true, name: "index_auto_pick_queue_entries_on_team_player"
    add_check_constraint :auto_pick_queue_entries, "queue_position >= 1", name: "chk_auto_pick_queue_entries_queue_position"
  end
end
