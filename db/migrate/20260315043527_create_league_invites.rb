class CreateLeagueInvites < ActiveRecord::Migration[8.1]
  def change
    create_table :league_invites do |t|
      t.references :league, null: false, foreign_key: true
      t.references :inviter, null: false, foreign_key: { to_table: :users }
      t.references :accepted_by, foreign_key: { to_table: :users }
      t.string :email, null: false
      t.string :token, null: false
      t.integer :status, null: false, default: 0
      t.datetime :accepted_at
      t.datetime :expires_at, null: false

      t.timestamps
    end

    add_index :league_invites, :token, unique: true
    add_index :league_invites, [ :league_id, :email, :status ]
  end
end
