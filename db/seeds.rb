league = League.find_or_create_by!(name: "Demo Guillotine League") do |record|
  record.competition_phase = :regular_season
  record.elimination_mode = :guillotine
  record.eliminate_per_period = 1
  record.elimination_metric = "round_points"
  record.tiebreaker = "bench_points"
  record.waiver_on_elimination = true
  record.waiver_claim_mode = :priority
  record.waiver_window_hours = 24
  record.lineup_lock = "per_game_kickoff"
  record.current_period_label = "Week 1"
end

commissioner = User.find_or_create_by!(email: "commissioner@demo.com") do |user|
  user.password = "password123"
  user.password_confirmation = "password123"
  user.name = "Demo Commissioner"
end

LeagueMembership.find_or_create_by!(league:, user: commissioner) do |membership|
  membership.role = :commissioner
end

[
  [ "Buffalo Blitz", "Alex" ],
  [ "Miami Meteors", "Taylor" ],
  [ "Jets Surge", "Jordan" ],
  [ "Patriots Pulse", "Casey" ]
].each do |team_name, manager_name|
  league.fantasy_teams.find_or_create_by!(name: team_name) do |team|
    team.manager_name = manager_name
    team.user = commissioner
  end
end

[
  [ "Patrick Mahomes", "KC", "QB" ],
  [ "Josh Allen", "BUF", "QB" ],
  [ "Christian McCaffrey", "SF", "RB" ],
  [ "Saquon Barkley", "PHI", "RB" ],
  [ "Justin Jefferson", "MIN", "WR" ],
  [ "Ja'Marr Chase", "CIN", "WR" ],
  [ "Travis Kelce", "KC", "TE" ],
  [ "Sam LaPorta", "DET", "TE" ],
  [ "Justin Tucker", "BAL", "K" ],
  [ "Cowboys Defense", "DAL", "DST" ]
].each do |full_name, nfl_team, position|
  Player.find_or_create_by!(full_name:, nfl_team:, position:) do |player|
    player.active = true
  end
end
