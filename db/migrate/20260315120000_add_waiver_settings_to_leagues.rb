class AddWaiverSettingsToLeagues < ActiveRecord::Migration[8.1]
  def change
    add_column :leagues, :waiver_claim_mode, :integer, null: false, default: 0
    add_column :leagues, :waiver_window_hours, :integer, null: false, default: 24

    add_check_constraint :leagues, "waiver_claim_mode IN (0, 1)", name: "chk_leagues_waiver_claim_mode"
    add_check_constraint :leagues, "waiver_window_hours BETWEEN 1 AND 168", name: "chk_leagues_waiver_window_hours"
  end
end
