class AddWaiverWeeklyScheduleFieldsToLeagues < ActiveRecord::Migration[8.1]
  def change
    add_column :leagues, :waiver_auto_process_day_of_week, :integer, null: false, default: 3
    add_column :leagues, :waiver_auto_process_hour, :integer, null: false, default: 2
    add_column :leagues, :waiver_auto_process_minute, :integer, null: false, default: 0
  end
end
