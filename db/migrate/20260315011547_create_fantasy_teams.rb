class CreateFantasyTeams < ActiveRecord::Migration[8.1]
  def change
    create_table :fantasy_teams do |t|
      t.references :league, null: false, foreign_key: true
      t.string :name, null: false
      t.string :manager_name, null: false
      t.datetime :eliminated_at

      t.timestamps
    end

    add_index :fantasy_teams, :eliminated_at
    add_index :fantasy_teams, [ :league_id, :name ], unique: true
  end
end
