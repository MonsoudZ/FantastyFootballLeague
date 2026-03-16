class AddLockTimestampsToLeaguesAndPlayers < ActiveRecord::Migration[8.1]
  def change
    add_column :leagues, :period_lock_at, :datetime
    add_column :players, :kickoff_at, :datetime

    add_index :leagues, :period_lock_at
    add_index :players, :kickoff_at
  end
end
