class EnforceOwnerOnFantasyTeams < ActiveRecord::Migration[8.1]
  def up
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
      INSERT INTO users (email, encrypted_password, created_at, updated_at)
      SELECT 'system-owner@fantasy.local', '', NOW(), NOW()
      WHERE NOT EXISTS (
        SELECT 1 FROM users WHERE email = 'system-owner@fantasy.local'
      )
    SQL

    execute <<~SQL
      UPDATE fantasy_teams
      SET user_id = (
        SELECT id
        FROM users
        WHERE email = 'system-owner@fantasy.local'
        LIMIT 1
      )
      WHERE user_id IS NULL
    SQL

    unresolved_count = select_value("SELECT COUNT(*) FROM fantasy_teams WHERE user_id IS NULL").to_i
    if unresolved_count.positive?
      raise ActiveRecord::IrreversibleMigration,
            "Cannot enforce fantasy_teams.user_id NOT NULL: #{unresolved_count} team(s) still have no owner."
    end

    change_column_null :fantasy_teams, :user_id, false
  end

  def down
    change_column_null :fantasy_teams, :user_id, true
  end
end
