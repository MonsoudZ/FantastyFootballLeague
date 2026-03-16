class CreateRosterSpots < ActiveRecord::Migration[8.1]
  def change
    create_table :roster_spots do |t|
      t.references :league, null: false, foreign_key: true
      t.references :fantasy_team, null: false, foreign_key: true
      t.references :player, null: false, foreign_key: true
      t.references :added_by, null: false, foreign_key: { to_table: :users }

      t.timestamps
    end

    add_index :roster_spots, [ :league_id, :player_id ], unique: true
    add_index :roster_spots, [ :fantasy_team_id, :created_at ]
  end
end
