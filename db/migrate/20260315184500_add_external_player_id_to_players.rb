class AddExternalPlayerIdToPlayers < ActiveRecord::Migration[8.1]
  def change
    add_column :players, :external_player_id, :string
    add_index :players, :external_player_id, unique: true
  end
end
