class AddOwnershipAndWaiverStateToFantasyTeams < ActiveRecord::Migration[8.1]
  def up
    add_reference :fantasy_teams, :user, foreign_key: true
    add_column :fantasy_teams, :waiver_priority_position, :integer, null: false, default: 1
    add_column :fantasy_teams, :faab_balance, :integer, null: false, default: 100

    execute <<~SQL
      UPDATE fantasy_teams AS teams
      SET user_id = memberships.user_id
      FROM league_memberships AS memberships
      WHERE memberships.league_id = teams.league_id
        AND memberships.role = 0
        AND teams.user_id IS NULL
    SQL

    execute <<~SQL
      WITH fallback_memberships AS (
        SELECT DISTINCT ON (league_id) league_id, user_id
        FROM league_memberships
        ORDER BY league_id, role ASC, created_at ASC
      )
      UPDATE fantasy_teams AS teams
      SET user_id = fallback_memberships.user_id
      FROM fallback_memberships
      WHERE fallback_memberships.league_id = teams.league_id
        AND teams.user_id IS NULL
    SQL

    execute <<~SQL
      WITH first_user AS (
        SELECT id
        FROM users
        ORDER BY created_at, id
        LIMIT 1
      )
      UPDATE fantasy_teams AS teams
      SET user_id = first_user.id
      FROM first_user
      WHERE teams.user_id IS NULL
    SQL

    execute <<~SQL
      WITH ranked_teams AS (
        SELECT id, ROW_NUMBER() OVER (PARTITION BY league_id ORDER BY created_at, id) AS priority_position
        FROM fantasy_teams
      )
      UPDATE fantasy_teams AS teams
      SET waiver_priority_position = ranked_teams.priority_position
      FROM ranked_teams
      WHERE ranked_teams.id = teams.id
    SQL

    add_index :fantasy_teams, [ :league_id, :waiver_priority_position ]
    add_check_constraint :fantasy_teams, "waiver_priority_position >= 1", name: "chk_fantasy_teams_waiver_priority"
    add_check_constraint :fantasy_teams, "faab_balance >= 0", name: "chk_fantasy_teams_faab_balance"
  end

  def down
    remove_check_constraint :fantasy_teams, name: "chk_fantasy_teams_faab_balance"
    remove_check_constraint :fantasy_teams, name: "chk_fantasy_teams_waiver_priority"
    remove_index :fantasy_teams, [ :league_id, :waiver_priority_position ]
    remove_column :fantasy_teams, :faab_balance
    remove_column :fantasy_teams, :waiver_priority_position
    remove_reference :fantasy_teams, :user, foreign_key: true
  end
end
