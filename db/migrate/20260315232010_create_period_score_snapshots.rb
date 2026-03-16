class CreatePeriodScoreSnapshots < ActiveRecord::Migration[8.1]
  def change
    create_table :period_score_snapshots do |t|
      t.references :league, null: false, foreign_key: true
      t.references :locked_by, null: false, foreign_key: { to_table: :users }
      t.string :period_label, null: false
      t.integer :season_year, null: false
      t.string :week_label, null: false
      t.string :source, null: false, default: "manual"
      t.jsonb :scoring_rules, null: false, default: {}
      t.datetime :locked_at, null: false

      t.timestamps
    end

    add_index :period_score_snapshots, [ :league_id, :period_label ], unique: true, name: "idx_period_score_snapshots_league_period"
    add_index :period_score_snapshots, [ :league_id, :locked_at ]
  end
end
