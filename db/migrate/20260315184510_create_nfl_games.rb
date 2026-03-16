class CreateNflGames < ActiveRecord::Migration[8.1]
  def change
    create_table :nfl_games do |t|
      t.string :external_game_id, null: false
      t.integer :season_year, null: false
      t.string :week_label, null: false
      t.datetime :starts_at, null: false
      t.integer :status, null: false, default: 0
      t.string :away_team_code, null: false
      t.string :home_team_code, null: false
      t.integer :away_score
      t.integer :home_score
      t.jsonb :source_payload, null: false, default: {}

      t.timestamps
    end

    add_index :nfl_games, :external_game_id, unique: true
    add_index :nfl_games, [ :season_year, :week_label, :starts_at ]
    add_check_constraint :nfl_games, "status IN (0, 1, 2, 3, 4)", name: "chk_nfl_games_status"
  end
end
