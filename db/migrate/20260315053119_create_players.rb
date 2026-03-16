class CreatePlayers < ActiveRecord::Migration[8.1]
  def change
    create_table :players do |t|
      t.string :full_name, null: false
      t.string :nfl_team, null: false
      t.string :position, null: false
      t.boolean :active, null: false, default: true

      t.timestamps
    end

    add_index :players, [ :full_name, :nfl_team, :position ], unique: true
    add_index :players, :position
  end
end
