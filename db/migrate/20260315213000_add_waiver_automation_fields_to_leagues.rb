class AddWaiverAutomationFieldsToLeagues < ActiveRecord::Migration[8.1]
  def change
    add_column :leagues, :auto_process_waivers, :boolean, null: false, default: false
    add_column :leagues, :waiver_auto_process_interval_minutes, :integer, null: false, default: 60
    add_column :leagues, :waiver_last_auto_processed_at, :datetime
    add_column :leagues, :waiver_last_auto_process_success, :boolean
    add_column :leagues, :waiver_last_auto_process_message, :text

    add_index :leagues, :auto_process_waivers
    add_index :leagues, :waiver_last_auto_processed_at
  end
end
