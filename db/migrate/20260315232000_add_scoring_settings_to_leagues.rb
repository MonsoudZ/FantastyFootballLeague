class AddScoringSettingsToLeagues < ActiveRecord::Migration[8.1]
  def change
    add_column :leagues, :passing_yards_per_point, :decimal, precision: 8, scale: 3, null: false, default: 25.0
    add_column :leagues, :passing_td_points, :decimal, precision: 6, scale: 2, null: false, default: 4.0
    add_column :leagues, :interception_points, :decimal, precision: 6, scale: 2, null: false, default: -2.0
    add_column :leagues, :rushing_yards_per_point, :decimal, precision: 8, scale: 3, null: false, default: 10.0
    add_column :leagues, :rushing_td_points, :decimal, precision: 6, scale: 2, null: false, default: 6.0
    add_column :leagues, :reception_points, :decimal, precision: 6, scale: 2, null: false, default: 1.0
    add_column :leagues, :receiving_yards_per_point, :decimal, precision: 8, scale: 3, null: false, default: 10.0
    add_column :leagues, :receiving_td_points, :decimal, precision: 6, scale: 2, null: false, default: 6.0
    add_column :leagues, :fumble_lost_points, :decimal, precision: 6, scale: 2, null: false, default: -2.0
  end
end
