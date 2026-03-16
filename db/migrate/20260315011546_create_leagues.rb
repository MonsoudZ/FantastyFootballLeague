class CreateLeagues < ActiveRecord::Migration[8.1]
  def change
    create_table :leagues do |t|
      t.string :name, null: false
      t.integer :competition_phase, null: false, default: 0
      t.integer :elimination_mode, null: false, default: 0
      t.integer :eliminate_per_period, null: false, default: 1
      t.string :elimination_metric, null: false, default: "round_points"
      t.string :tiebreaker, null: false, default: "bench_points"
      t.boolean :waiver_on_elimination, null: false, default: true
      t.string :lineup_lock, null: false, default: "per_game_kickoff"
      t.string :current_period_label, null: false, default: "Week 1"

      t.timestamps
    end

    add_index :leagues, :name
  end
end
