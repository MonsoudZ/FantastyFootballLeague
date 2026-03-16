class CreateWaiverClaims < ActiveRecord::Migration[8.1]
  def change
    create_table :waiver_claims do |t|
      t.references :league, null: false, foreign_key: true
      t.references :fantasy_team, null: false, foreign_key: true
      t.references :player, null: false, foreign_key: true
      t.references :submitted_by, null: false, foreign_key: { to_table: :users }
      t.integer :bid_amount
      t.integer :priority_rank
      t.integer :status, null: false, default: 0
      t.datetime :window_closes_at, null: false
      t.datetime :processed_at

      t.timestamps
    end

    add_index :waiver_claims, [ :league_id, :status, :window_closes_at ]
    add_index :waiver_claims, [ :league_id, :player_id, :status ]
    add_index :waiver_claims, [ :league_id, :fantasy_team_id, :player_id, :status ],
              unique: true,
              where: "status = 0",
              name: "idx_waiver_claims_pending_team_player"

    add_check_constraint :waiver_claims, "status IN (0, 1, 2, 3)", name: "chk_waiver_claims_status"
    add_check_constraint :waiver_claims, "bid_amount IS NULL OR bid_amount >= 0", name: "chk_waiver_claims_bid_amount"
    add_check_constraint :waiver_claims, "priority_rank IS NULL OR priority_rank >= 1", name: "chk_waiver_claims_priority_rank"
  end
end
