class CreateDraftsAndAuctioning < ActiveRecord::Migration[8.1]
  def change
    add_column :leagues, :draft_rounds, :integer, null: false, default: 16

    create_table :drafts do |t|
      t.references :league, null: false, foreign_key: true
      t.references :started_by, foreign_key: { to_table: :users }
      t.integer :status, null: false, default: 0
      t.integer :draft_type, null: false, default: 0
      t.integer :rounds_count, null: false, default: 16
      t.integer :pick_seconds, null: false, default: 90
      t.integer :auction_budget, null: false, default: 200
      t.boolean :randomize_order, null: false, default: true
      t.boolean :third_round_reversal, null: false, default: false
      t.datetime :started_at
      t.datetime :completed_at
      t.timestamps
    end

    create_table :draft_slots do |t|
      t.references :draft, null: false, foreign_key: true
      t.references :fantasy_team, null: false, foreign_key: true
      t.integer :slot_number, null: false
      t.timestamps
    end

    create_table :draft_picks do |t|
      t.references :draft, null: false, foreign_key: true
      t.references :fantasy_team, null: false, foreign_key: true
      t.references :player, null: false, foreign_key: true
      t.references :made_by, null: false, foreign_key: { to_table: :users }
      t.integer :pick_number, null: false
      t.integer :round_number, null: false
      t.integer :slot_number, null: false
      t.integer :acquisition_mode, null: false, default: 0
      t.integer :bid_amount
      t.timestamps
    end

    create_table :auction_nominations do |t|
      t.references :draft, null: false, foreign_key: true
      t.references :player, null: false, foreign_key: true
      t.references :nominated_by_team, null: false, foreign_key: { to_table: :fantasy_teams }
      t.integer :nomination_number, null: false
      t.integer :status, null: false, default: 0
      t.datetime :opened_at, null: false
      t.datetime :closed_at
      t.references :winning_fantasy_team, foreign_key: { to_table: :fantasy_teams }
      t.integer :winning_bid, null: false, default: 0
      t.timestamps
    end

    create_table :auction_bids do |t|
      t.references :auction_nomination, null: false, foreign_key: true
      t.references :fantasy_team, null: false, foreign_key: true
      t.references :placed_by, null: false, foreign_key: { to_table: :users }
      t.integer :bid_amount, null: false
      t.timestamps
    end

    add_index :drafts, [ :league_id, :status ]
    add_index :draft_slots, [ :draft_id, :slot_number ], unique: true
    add_index :draft_slots, [ :draft_id, :fantasy_team_id ], unique: true
    add_index :draft_picks, [ :draft_id, :pick_number ], unique: true
    add_index :draft_picks, [ :draft_id, :player_id ], unique: true
    add_index :auction_nominations, [ :draft_id, :nomination_number ], unique: true
    add_index :auction_nominations, [ :draft_id, :status ]
    add_index :auction_nominations, [ :draft_id, :player_id ], unique: true
    add_index :auction_bids, [ :auction_nomination_id, :bid_amount ]

    add_check_constraint :leagues, "draft_rounds >= 1 AND draft_rounds <= 30", name: "chk_leagues_draft_rounds"

    add_check_constraint :drafts, "status IN (0, 1, 2)", name: "chk_drafts_status"
    add_check_constraint :drafts, "draft_type IN (0, 1, 2)", name: "chk_drafts_draft_type"
    add_check_constraint :drafts, "rounds_count >= 1 AND rounds_count <= 30", name: "chk_drafts_rounds_count"
    add_check_constraint :drafts, "pick_seconds >= 15 AND pick_seconds <= 600", name: "chk_drafts_pick_seconds"
    add_check_constraint :drafts, "auction_budget >= 10 AND auction_budget <= 5000", name: "chk_drafts_auction_budget"

    add_check_constraint :draft_slots, "slot_number >= 1", name: "chk_draft_slots_slot_number"

    add_check_constraint :draft_picks, "pick_number >= 1", name: "chk_draft_picks_pick_number"
    add_check_constraint :draft_picks, "round_number >= 1", name: "chk_draft_picks_round_number"
    add_check_constraint :draft_picks, "slot_number >= 1", name: "chk_draft_picks_slot_number"
    add_check_constraint :draft_picks, "acquisition_mode IN (0, 1)", name: "chk_draft_picks_acquisition_mode"
    add_check_constraint :draft_picks, "bid_amount IS NULL OR bid_amount >= 0", name: "chk_draft_picks_bid_amount"

    add_check_constraint :auction_nominations,
                         "nomination_number >= 1",
                         name: "chk_auction_nominations_nomination_number"
    add_check_constraint :auction_nominations, "status IN (0, 1, 2)", name: "chk_auction_nominations_status"
    add_check_constraint :auction_nominations, "winning_bid >= 0", name: "chk_auction_nominations_winning_bid"

    add_check_constraint :auction_bids, "bid_amount > 0", name: "chk_auction_bids_bid_amount"
  end
end
