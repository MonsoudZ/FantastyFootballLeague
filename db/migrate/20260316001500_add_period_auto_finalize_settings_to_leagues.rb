class AddPeriodAutoFinalizeSettingsToLeagues < ActiveRecord::Migration[8.1]
  def change
    add_column :leagues, :auto_finalize_period, :boolean, null: false, default: false
    add_column :leagues, :period_auto_finalize_with_auto_score, :boolean, null: false, default: true
    add_column :leagues, :period_auto_finalize_day_of_week, :integer, null: false, default: 3
    add_column :leagues, :period_auto_finalize_hour, :integer, null: false, default: 2
    add_column :leagues, :period_auto_finalize_minute, :integer, null: false, default: 0
    add_column :leagues, :period_auto_finalize_time_zone, :string, null: false, default: "Eastern Time (US & Canada)"
    add_column :leagues, :period_last_auto_finalized_at, :datetime
    add_column :leagues, :period_last_auto_finalize_success, :boolean
    add_column :leagues, :period_last_auto_finalize_message, :text

    add_index :leagues, :auto_finalize_period
    add_index :leagues, :period_auto_finalize_time_zone
    add_index :leagues, :period_last_auto_finalized_at
  end
end
