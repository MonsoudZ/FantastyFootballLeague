class CreateLeagueMemberships < ActiveRecord::Migration[8.1]
  def change
    create_table :league_memberships do |t|
      t.references :user, null: false, foreign_key: true
      t.references :league, null: false, foreign_key: true
      t.integer :role, null: false, default: 1

      t.timestamps
    end

    add_index :league_memberships, [ :league_id, :user_id ], unique: true
  end
end
