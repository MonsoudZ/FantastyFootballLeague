class AddDraftSettingsToLeagues < ActiveRecord::Migration[8.1]
  def change
    add_column :leagues, :draft_type, :integer, null: false, default: 0
    add_column :leagues, :draft_pick_seconds, :integer, null: false, default: 90
    add_column :leagues, :auction_budget, :integer, null: false, default: 200
    add_column :leagues, :draft_randomize_order, :boolean, null: false, default: true
    add_column :leagues, :draft_third_round_reversal, :boolean, null: false, default: false

    add_index :leagues, :draft_type

    add_check_constraint :leagues, "draft_type IN (0, 1, 2)", name: "chk_leagues_draft_type"
    add_check_constraint :leagues,
                         "draft_pick_seconds >= 15 AND draft_pick_seconds <= 600",
                         name: "chk_leagues_draft_pick_seconds"
    add_check_constraint :leagues,
                         "auction_budget >= 10 AND auction_budget <= 5000",
                         name: "chk_leagues_auction_budget"
  end
end
