class AddWaiverAutoProcessTimeZoneToLeagues < ActiveRecord::Migration[8.1]
  def change
    add_column :leagues, :waiver_auto_process_time_zone, :string, null: false, default: "Eastern Time (US & Canada)"
    add_index :leagues, :waiver_auto_process_time_zone
  end
end
