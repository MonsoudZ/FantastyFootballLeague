class CreatePeriodScores < ActiveRecord::Migration[8.1]
  def change
    create_table :period_scores do |t|
      t.references :league, null: false, foreign_key: true
      t.references :fantasy_team, null: false, foreign_key: true
      t.string :period_label, null: false
      t.decimal :points, precision: 8, scale: 2, null: false, default: 0
      t.decimal :bench_points, precision: 8, scale: 2, null: false, default: 0

      t.timestamps
    end

    add_index :period_scores, [ :league_id, :fantasy_team_id, :period_label ], unique: true
  end
end
