class CreateNflImportRuns < ActiveRecord::Migration[8.1]
  def change
    create_table :nfl_import_runs do |t|
      t.references :league, null: false, foreign_key: true
      t.references :performed_by, null: false, foreign_key: { to_table: :users }
      t.integer :status, null: false, default: 0
      t.string :provider_key, null: false
      t.integer :season_year, null: false
      t.string :week_label, null: false
      t.text :message, null: false
      t.jsonb :warnings, null: false, default: []
      t.integer :imported_games_count, null: false, default: 0
      t.integer :imported_stat_lines_count, null: false, default: 0
      t.datetime :started_at
      t.datetime :finished_at

      t.timestamps
    end

    add_index :nfl_import_runs, [ :league_id, :created_at ]
    add_index :nfl_import_runs, [ :season_year, :week_label, :created_at ], name: "index_nfl_import_runs_on_season_week_created"
  end
end
