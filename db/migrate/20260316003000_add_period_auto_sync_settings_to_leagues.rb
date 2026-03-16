class AddPeriodAutoSyncSettingsToLeagues < ActiveRecord::Migration[8.1]
  def change
    add_column :leagues, :period_auto_finalize_with_nfl_sync, :boolean, null: false, default: false
    add_column :leagues, :period_auto_finalize_sync_provider_key, :string, null: false, default: "file"

    add_index :leagues, :period_auto_finalize_with_nfl_sync
  end
end
