class CreateEliminationEvents < ActiveRecord::Migration[8.1]
  def change
    create_table :elimination_events do |t|
      t.references :league, null: false, foreign_key: true
      t.references :fantasy_team, null: false, foreign_key: true
      t.string :period_label, null: false
      t.decimal :points, precision: 8, scale: 2, null: false, default: 0
      t.decimal :bench_points, precision: 8, scale: 2, null: false, default: 0
      t.string :reason, null: false

      t.timestamps
    end

    add_index :elimination_events, [ :league_id, :created_at ]
  end
end
