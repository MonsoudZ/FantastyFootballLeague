class CreateLeagueTransactions < ActiveRecord::Migration[8.1]
  def change
    create_table :league_transactions do |t|
      t.references :league, null: false, foreign_key: true
      t.references :fantasy_team, null: false, foreign_key: true
      t.references :player, null: false, foreign_key: true
      t.references :performed_by, null: false, foreign_key: { to_table: :users }
      t.integer :transaction_type, null: false, default: 0

      t.timestamps
    end

    add_index :league_transactions, [ :league_id, :created_at ]
  end
end
