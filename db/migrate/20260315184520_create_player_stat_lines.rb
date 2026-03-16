class CreatePlayerStatLines < ActiveRecord::Migration[8.1]
  def change
    create_table :player_stat_lines do |t|
      t.references :nfl_game, null: false, foreign_key: true
      t.references :player, foreign_key: true
      t.string :external_player_id, null: false
      t.string :team_code, null: false
      t.string :position, null: false
      t.integer :passing_yards, null: false, default: 0
      t.integer :passing_tds, null: false, default: 0
      t.integer :interceptions, null: false, default: 0
      t.integer :rushing_yards, null: false, default: 0
      t.integer :rushing_tds, null: false, default: 0
      t.integer :receptions, null: false, default: 0
      t.integer :receiving_yards, null: false, default: 0
      t.integer :receiving_tds, null: false, default: 0
      t.integer :fumbles_lost, null: false, default: 0
      t.decimal :fantasy_points, precision: 8, scale: 2
      t.jsonb :source_payload, null: false, default: {}

      t.timestamps
    end

    add_index :player_stat_lines, [ :nfl_game_id, :external_player_id ], unique: true
    add_index :player_stat_lines, [ :player_id, :created_at ]
  end
end
