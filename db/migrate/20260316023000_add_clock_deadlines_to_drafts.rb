class AddClockDeadlinesToDrafts < ActiveRecord::Migration[8.1]
  def change
    add_column :drafts, :active_pick_deadline_at, :datetime
    add_column :drafts, :active_nomination_deadline_at, :datetime

    add_index :drafts, :active_pick_deadline_at
    add_index :drafts, :active_nomination_deadline_at
  end
end
