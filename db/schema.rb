# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[8.1].define(version: 2026_03_16_023001) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pg_catalog.plpgsql"

  create_table "auction_bids", force: :cascade do |t|
    t.bigint "auction_nomination_id", null: false
    t.integer "bid_amount", null: false
    t.datetime "created_at", null: false
    t.bigint "fantasy_team_id", null: false
    t.bigint "placed_by_id", null: false
    t.datetime "updated_at", null: false
    t.index ["auction_nomination_id", "bid_amount"], name: "index_auction_bids_on_auction_nomination_id_and_bid_amount"
    t.index ["auction_nomination_id"], name: "index_auction_bids_on_auction_nomination_id"
    t.index ["fantasy_team_id"], name: "index_auction_bids_on_fantasy_team_id"
    t.index ["placed_by_id"], name: "index_auction_bids_on_placed_by_id"
    t.check_constraint "bid_amount > 0", name: "chk_auction_bids_bid_amount"
  end

  create_table "auction_nominations", force: :cascade do |t|
    t.datetime "closed_at"
    t.datetime "created_at", null: false
    t.bigint "draft_id", null: false
    t.bigint "nominated_by_team_id", null: false
    t.integer "nomination_number", null: false
    t.datetime "opened_at", null: false
    t.bigint "player_id", null: false
    t.integer "status", default: 0, null: false
    t.datetime "updated_at", null: false
    t.integer "winning_bid", default: 0, null: false
    t.bigint "winning_fantasy_team_id"
    t.index ["draft_id", "nomination_number"], name: "index_auction_nominations_on_draft_id_and_nomination_number", unique: true
    t.index ["draft_id", "player_id"], name: "index_auction_nominations_on_draft_id_and_player_id", unique: true
    t.index ["draft_id", "status"], name: "index_auction_nominations_on_draft_id_and_status"
    t.index ["draft_id"], name: "index_auction_nominations_on_draft_id"
    t.index ["nominated_by_team_id"], name: "index_auction_nominations_on_nominated_by_team_id"
    t.index ["player_id"], name: "index_auction_nominations_on_player_id"
    t.index ["winning_fantasy_team_id"], name: "index_auction_nominations_on_winning_fantasy_team_id"
    t.check_constraint "nomination_number >= 1", name: "chk_auction_nominations_nomination_number"
    t.check_constraint "status = ANY (ARRAY[0, 1, 2])", name: "chk_auction_nominations_status"
    t.check_constraint "winning_bid >= 0", name: "chk_auction_nominations_winning_bid"
  end

  create_table "auto_pick_queue_entries", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.bigint "draft_id", null: false
    t.bigint "fantasy_team_id", null: false
    t.bigint "player_id", null: false
    t.integer "queue_position", null: false
    t.datetime "updated_at", null: false
    t.index ["draft_id", "fantasy_team_id", "player_id"], name: "index_auto_pick_queue_entries_on_team_player", unique: true
    t.index ["draft_id", "fantasy_team_id", "queue_position"], name: "index_auto_pick_queue_entries_on_team_position", unique: true
    t.index ["draft_id"], name: "index_auto_pick_queue_entries_on_draft_id"
    t.index ["fantasy_team_id"], name: "index_auto_pick_queue_entries_on_fantasy_team_id"
    t.index ["player_id"], name: "index_auto_pick_queue_entries_on_player_id"
    t.check_constraint "queue_position >= 1", name: "chk_auto_pick_queue_entries_queue_position"
  end

  create_table "draft_picks", force: :cascade do |t|
    t.integer "acquisition_mode", default: 0, null: false
    t.integer "bid_amount"
    t.datetime "created_at", null: false
    t.bigint "draft_id", null: false
    t.bigint "fantasy_team_id", null: false
    t.bigint "made_by_id", null: false
    t.integer "pick_number", null: false
    t.bigint "player_id", null: false
    t.integer "round_number", null: false
    t.integer "slot_number", null: false
    t.datetime "updated_at", null: false
    t.index ["draft_id", "pick_number"], name: "index_draft_picks_on_draft_id_and_pick_number", unique: true
    t.index ["draft_id", "player_id"], name: "index_draft_picks_on_draft_id_and_player_id", unique: true
    t.index ["draft_id"], name: "index_draft_picks_on_draft_id"
    t.index ["fantasy_team_id"], name: "index_draft_picks_on_fantasy_team_id"
    t.index ["made_by_id"], name: "index_draft_picks_on_made_by_id"
    t.index ["player_id"], name: "index_draft_picks_on_player_id"
    t.check_constraint "acquisition_mode = ANY (ARRAY[0, 1])", name: "chk_draft_picks_acquisition_mode"
    t.check_constraint "bid_amount IS NULL OR bid_amount >= 0", name: "chk_draft_picks_bid_amount"
    t.check_constraint "pick_number >= 1", name: "chk_draft_picks_pick_number"
    t.check_constraint "round_number >= 1", name: "chk_draft_picks_round_number"
    t.check_constraint "slot_number >= 1", name: "chk_draft_picks_slot_number"
  end

  create_table "draft_slots", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.bigint "draft_id", null: false
    t.bigint "fantasy_team_id", null: false
    t.integer "slot_number", null: false
    t.datetime "updated_at", null: false
    t.index ["draft_id", "fantasy_team_id"], name: "index_draft_slots_on_draft_id_and_fantasy_team_id", unique: true
    t.index ["draft_id", "slot_number"], name: "index_draft_slots_on_draft_id_and_slot_number", unique: true
    t.index ["draft_id"], name: "index_draft_slots_on_draft_id"
    t.index ["fantasy_team_id"], name: "index_draft_slots_on_fantasy_team_id"
    t.check_constraint "slot_number >= 1", name: "chk_draft_slots_slot_number"
  end

  create_table "drafts", force: :cascade do |t|
    t.datetime "active_nomination_deadline_at"
    t.datetime "active_pick_deadline_at"
    t.integer "auction_budget", default: 200, null: false
    t.datetime "completed_at"
    t.datetime "created_at", null: false
    t.integer "draft_type", default: 0, null: false
    t.bigint "league_id", null: false
    t.integer "pick_seconds", default: 90, null: false
    t.boolean "randomize_order", default: true, null: false
    t.integer "rounds_count", default: 16, null: false
    t.datetime "started_at"
    t.bigint "started_by_id"
    t.integer "status", default: 0, null: false
    t.boolean "third_round_reversal", default: false, null: false
    t.datetime "updated_at", null: false
    t.index ["active_nomination_deadline_at"], name: "index_drafts_on_active_nomination_deadline_at"
    t.index ["active_pick_deadline_at"], name: "index_drafts_on_active_pick_deadline_at"
    t.index ["league_id", "status"], name: "index_drafts_on_league_id_and_status"
    t.index ["league_id"], name: "index_drafts_on_league_id"
    t.index ["started_by_id"], name: "index_drafts_on_started_by_id"
    t.check_constraint "auction_budget >= 10 AND auction_budget <= 5000", name: "chk_drafts_auction_budget"
    t.check_constraint "draft_type = ANY (ARRAY[0, 1, 2])", name: "chk_drafts_draft_type"
    t.check_constraint "pick_seconds >= 15 AND pick_seconds <= 600", name: "chk_drafts_pick_seconds"
    t.check_constraint "rounds_count >= 1 AND rounds_count <= 30", name: "chk_drafts_rounds_count"
    t.check_constraint "status = ANY (ARRAY[0, 1, 2])", name: "chk_drafts_status"
  end

  create_table "elimination_events", force: :cascade do |t|
    t.decimal "bench_points", precision: 8, scale: 2, default: "0.0", null: false
    t.datetime "created_at", null: false
    t.bigint "fantasy_team_id", null: false
    t.bigint "league_id", null: false
    t.string "period_label", null: false
    t.decimal "points", precision: 8, scale: 2, default: "0.0", null: false
    t.string "reason", null: false
    t.datetime "updated_at", null: false
    t.index ["fantasy_team_id"], name: "index_elimination_events_on_fantasy_team_id"
    t.index ["league_id", "created_at"], name: "index_elimination_events_on_league_id_and_created_at"
    t.index ["league_id"], name: "index_elimination_events_on_league_id"
  end

  create_table "fantasy_teams", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.datetime "eliminated_at"
    t.integer "faab_balance", default: 100, null: false
    t.bigint "league_id", null: false
    t.string "manager_name", null: false
    t.string "name", null: false
    t.datetime "updated_at", null: false
    t.bigint "user_id", null: false
    t.integer "waiver_priority_position", default: 1, null: false
    t.index ["eliminated_at"], name: "index_fantasy_teams_on_eliminated_at"
    t.index ["league_id", "name"], name: "index_fantasy_teams_on_league_id_and_name", unique: true
    t.index ["league_id", "waiver_priority_position"], name: "index_fantasy_teams_on_league_id_and_waiver_priority_position"
    t.index ["league_id"], name: "index_fantasy_teams_on_league_id"
    t.index ["user_id"], name: "index_fantasy_teams_on_user_id"
    t.check_constraint "faab_balance >= 0", name: "chk_fantasy_teams_faab_balance"
    t.check_constraint "waiver_priority_position >= 1", name: "chk_fantasy_teams_waiver_priority"
  end

  create_table "league_invites", force: :cascade do |t|
    t.datetime "accepted_at"
    t.bigint "accepted_by_id"
    t.datetime "created_at", null: false
    t.string "email", null: false
    t.datetime "expires_at", null: false
    t.bigint "inviter_id", null: false
    t.bigint "league_id", null: false
    t.integer "status", default: 0, null: false
    t.string "token", null: false
    t.datetime "updated_at", null: false
    t.index ["accepted_by_id"], name: "index_league_invites_on_accepted_by_id"
    t.index ["inviter_id"], name: "index_league_invites_on_inviter_id"
    t.index ["league_id", "email", "status"], name: "index_league_invites_on_league_id_and_email_and_status"
    t.index ["league_id"], name: "index_league_invites_on_league_id"
    t.index ["token"], name: "index_league_invites_on_token", unique: true
  end

  create_table "league_memberships", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.bigint "league_id", null: false
    t.integer "role", default: 1, null: false
    t.datetime "updated_at", null: false
    t.bigint "user_id", null: false
    t.index ["league_id", "user_id"], name: "index_league_memberships_on_league_id_and_user_id", unique: true
    t.index ["league_id"], name: "index_league_memberships_on_league_id"
    t.index ["user_id"], name: "index_league_memberships_on_user_id"
  end

  create_table "league_transactions", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.bigint "fantasy_team_id", null: false
    t.bigint "league_id", null: false
    t.bigint "performed_by_id", null: false
    t.bigint "player_id", null: false
    t.integer "transaction_type", default: 0, null: false
    t.datetime "updated_at", null: false
    t.index ["fantasy_team_id"], name: "index_league_transactions_on_fantasy_team_id"
    t.index ["league_id", "created_at"], name: "index_league_transactions_on_league_id_and_created_at"
    t.index ["league_id"], name: "index_league_transactions_on_league_id"
    t.index ["performed_by_id"], name: "index_league_transactions_on_performed_by_id"
    t.index ["player_id"], name: "index_league_transactions_on_player_id"
  end

  create_table "leagues", force: :cascade do |t|
    t.integer "auction_budget", default: 200, null: false
    t.boolean "auto_finalize_period", default: false, null: false
    t.boolean "auto_process_waivers", default: false, null: false
    t.integer "competition_phase", default: 0, null: false
    t.datetime "created_at", null: false
    t.string "current_period_label", default: "Week 1", null: false
    t.integer "draft_pick_seconds", default: 90, null: false
    t.boolean "draft_randomize_order", default: true, null: false
    t.integer "draft_rounds", default: 16, null: false
    t.boolean "draft_third_round_reversal", default: false, null: false
    t.integer "draft_type", default: 0, null: false
    t.integer "eliminate_per_period", default: 1, null: false
    t.string "elimination_metric", default: "round_points", null: false
    t.integer "elimination_mode", default: 0, null: false
    t.decimal "fumble_lost_points", precision: 6, scale: 2, default: "-2.0", null: false
    t.decimal "interception_points", precision: 6, scale: 2, default: "-2.0", null: false
    t.string "lineup_lock", default: "per_game_kickoff", null: false
    t.string "name", null: false
    t.decimal "passing_td_points", precision: 6, scale: 2, default: "4.0", null: false
    t.decimal "passing_yards_per_point", precision: 8, scale: 3, default: "25.0", null: false
    t.integer "period_auto_finalize_day_of_week", default: 3, null: false
    t.integer "period_auto_finalize_hour", default: 2, null: false
    t.integer "period_auto_finalize_minute", default: 0, null: false
    t.string "period_auto_finalize_sync_provider_key", default: "file", null: false
    t.string "period_auto_finalize_time_zone", default: "Eastern Time (US & Canada)", null: false
    t.boolean "period_auto_finalize_with_auto_score", default: true, null: false
    t.boolean "period_auto_finalize_with_nfl_sync", default: false, null: false
    t.text "period_last_auto_finalize_message"
    t.boolean "period_last_auto_finalize_success"
    t.datetime "period_last_auto_finalized_at"
    t.datetime "period_lock_at"
    t.decimal "receiving_td_points", precision: 6, scale: 2, default: "6.0", null: false
    t.decimal "receiving_yards_per_point", precision: 8, scale: 3, default: "10.0", null: false
    t.decimal "reception_points", precision: 6, scale: 2, default: "1.0", null: false
    t.decimal "rushing_td_points", precision: 6, scale: 2, default: "6.0", null: false
    t.decimal "rushing_yards_per_point", precision: 8, scale: 3, default: "10.0", null: false
    t.string "tiebreaker", default: "bench_points", null: false
    t.datetime "updated_at", null: false
    t.integer "waiver_auto_process_day_of_week", default: 3, null: false
    t.integer "waiver_auto_process_hour", default: 2, null: false
    t.integer "waiver_auto_process_interval_minutes", default: 60, null: false
    t.integer "waiver_auto_process_minute", default: 0, null: false
    t.string "waiver_auto_process_time_zone", default: "Eastern Time (US & Canada)", null: false
    t.integer "waiver_claim_mode", default: 0, null: false
    t.text "waiver_last_auto_process_message"
    t.boolean "waiver_last_auto_process_success"
    t.datetime "waiver_last_auto_processed_at"
    t.boolean "waiver_on_elimination", default: true, null: false
    t.integer "waiver_window_hours", default: 24, null: false
    t.index ["auto_finalize_period"], name: "index_leagues_on_auto_finalize_period"
    t.index ["auto_process_waivers"], name: "index_leagues_on_auto_process_waivers"
    t.index ["draft_type"], name: "index_leagues_on_draft_type"
    t.index ["name"], name: "index_leagues_on_name"
    t.index ["period_auto_finalize_time_zone"], name: "index_leagues_on_period_auto_finalize_time_zone"
    t.index ["period_auto_finalize_with_nfl_sync"], name: "index_leagues_on_period_auto_finalize_with_nfl_sync"
    t.index ["period_last_auto_finalized_at"], name: "index_leagues_on_period_last_auto_finalized_at"
    t.index ["period_lock_at"], name: "index_leagues_on_period_lock_at"
    t.index ["waiver_auto_process_time_zone"], name: "index_leagues_on_waiver_auto_process_time_zone"
    t.index ["waiver_last_auto_processed_at"], name: "index_leagues_on_waiver_last_auto_processed_at"
    t.check_constraint "auction_budget >= 10 AND auction_budget <= 5000", name: "chk_leagues_auction_budget"
    t.check_constraint "draft_pick_seconds >= 15 AND draft_pick_seconds <= 600", name: "chk_leagues_draft_pick_seconds"
    t.check_constraint "draft_rounds >= 1 AND draft_rounds <= 30", name: "chk_leagues_draft_rounds"
    t.check_constraint "draft_type = ANY (ARRAY[0, 1, 2])", name: "chk_leagues_draft_type"
    t.check_constraint "waiver_claim_mode = ANY (ARRAY[0, 1])", name: "chk_leagues_waiver_claim_mode"
    t.check_constraint "waiver_window_hours >= 1 AND waiver_window_hours <= 168", name: "chk_leagues_waiver_window_hours"
  end

  create_table "nfl_games", force: :cascade do |t|
    t.integer "away_score"
    t.string "away_team_code", null: false
    t.datetime "created_at", null: false
    t.string "external_game_id", null: false
    t.integer "home_score"
    t.string "home_team_code", null: false
    t.integer "season_year", null: false
    t.jsonb "source_payload", default: {}, null: false
    t.datetime "starts_at", null: false
    t.integer "status", default: 0, null: false
    t.datetime "updated_at", null: false
    t.string "week_label", null: false
    t.index ["external_game_id"], name: "index_nfl_games_on_external_game_id", unique: true
    t.index ["season_year", "week_label", "starts_at"], name: "index_nfl_games_on_season_year_and_week_label_and_starts_at"
    t.check_constraint "status = ANY (ARRAY[0, 1, 2, 3, 4])", name: "chk_nfl_games_status"
  end

  create_table "nfl_import_runs", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.datetime "finished_at"
    t.integer "imported_games_count", default: 0, null: false
    t.integer "imported_stat_lines_count", default: 0, null: false
    t.bigint "league_id", null: false
    t.text "message", null: false
    t.bigint "performed_by_id", null: false
    t.string "provider_key", null: false
    t.integer "season_year", null: false
    t.datetime "started_at"
    t.integer "status", default: 0, null: false
    t.datetime "updated_at", null: false
    t.jsonb "warnings", default: [], null: false
    t.string "week_label", null: false
    t.index ["league_id", "created_at"], name: "index_nfl_import_runs_on_league_id_and_created_at"
    t.index ["league_id"], name: "index_nfl_import_runs_on_league_id"
    t.index ["performed_by_id"], name: "index_nfl_import_runs_on_performed_by_id"
    t.index ["season_year", "week_label", "created_at"], name: "index_nfl_import_runs_on_season_week_created"
  end

  create_table "period_score_snapshots", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.bigint "league_id", null: false
    t.datetime "locked_at", null: false
    t.bigint "locked_by_id", null: false
    t.string "period_label", null: false
    t.jsonb "scoring_rules", default: {}, null: false
    t.integer "season_year", null: false
    t.string "source", default: "manual", null: false
    t.datetime "updated_at", null: false
    t.string "week_label", null: false
    t.index ["league_id", "locked_at"], name: "index_period_score_snapshots_on_league_id_and_locked_at"
    t.index ["league_id", "period_label"], name: "idx_period_score_snapshots_league_period", unique: true
    t.index ["league_id"], name: "index_period_score_snapshots_on_league_id"
    t.index ["locked_by_id"], name: "index_period_score_snapshots_on_locked_by_id"
  end

  create_table "period_scores", force: :cascade do |t|
    t.decimal "bench_points", precision: 8, scale: 2, default: "0.0", null: false
    t.datetime "created_at", null: false
    t.bigint "fantasy_team_id", null: false
    t.bigint "league_id", null: false
    t.string "period_label", null: false
    t.decimal "points", precision: 8, scale: 2, default: "0.0", null: false
    t.datetime "updated_at", null: false
    t.index ["fantasy_team_id"], name: "index_period_scores_on_fantasy_team_id"
    t.index ["league_id", "fantasy_team_id", "period_label"], name: "idx_on_league_id_fantasy_team_id_period_label_aa125f4d29", unique: true
    t.index ["league_id"], name: "index_period_scores_on_league_id"
  end

  create_table "player_stat_lines", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.string "external_player_id", null: false
    t.decimal "fantasy_points", precision: 8, scale: 2
    t.integer "fumbles_lost", default: 0, null: false
    t.integer "interceptions", default: 0, null: false
    t.bigint "nfl_game_id", null: false
    t.integer "passing_tds", default: 0, null: false
    t.integer "passing_yards", default: 0, null: false
    t.bigint "player_id"
    t.string "position", null: false
    t.integer "receiving_tds", default: 0, null: false
    t.integer "receiving_yards", default: 0, null: false
    t.integer "receptions", default: 0, null: false
    t.integer "rushing_tds", default: 0, null: false
    t.integer "rushing_yards", default: 0, null: false
    t.jsonb "source_payload", default: {}, null: false
    t.string "team_code", null: false
    t.datetime "updated_at", null: false
    t.index ["nfl_game_id", "external_player_id"], name: "index_player_stat_lines_on_nfl_game_id_and_external_player_id", unique: true
    t.index ["nfl_game_id"], name: "index_player_stat_lines_on_nfl_game_id"
    t.index ["player_id", "created_at"], name: "index_player_stat_lines_on_player_id_and_created_at"
    t.index ["player_id"], name: "index_player_stat_lines_on_player_id"
  end

  create_table "players", force: :cascade do |t|
    t.boolean "active", default: true, null: false
    t.datetime "created_at", null: false
    t.string "external_player_id"
    t.string "full_name", null: false
    t.datetime "kickoff_at"
    t.string "nfl_team", null: false
    t.string "position", null: false
    t.datetime "updated_at", null: false
    t.index ["external_player_id"], name: "index_players_on_external_player_id", unique: true
    t.index ["full_name", "nfl_team", "position"], name: "index_players_on_full_name_and_nfl_team_and_position", unique: true
    t.index ["kickoff_at"], name: "index_players_on_kickoff_at"
    t.index ["position"], name: "index_players_on_position"
  end

  create_table "roster_spots", force: :cascade do |t|
    t.bigint "added_by_id", null: false
    t.datetime "created_at", null: false
    t.bigint "fantasy_team_id", null: false
    t.bigint "league_id", null: false
    t.bigint "player_id", null: false
    t.integer "slot", default: 7, null: false
    t.datetime "updated_at", null: false
    t.index ["added_by_id"], name: "index_roster_spots_on_added_by_id"
    t.index ["fantasy_team_id", "created_at"], name: "index_roster_spots_on_fantasy_team_id_and_created_at"
    t.index ["fantasy_team_id", "slot"], name: "index_roster_spots_on_fantasy_team_id_and_slot"
    t.index ["fantasy_team_id"], name: "index_roster_spots_on_fantasy_team_id"
    t.index ["league_id", "player_id"], name: "index_roster_spots_on_league_id_and_player_id", unique: true
    t.index ["league_id"], name: "index_roster_spots_on_league_id"
    t.index ["player_id"], name: "index_roster_spots_on_player_id"
    t.check_constraint "slot = ANY (ARRAY[0, 1, 2, 3, 4, 5, 6, 7])", name: "chk_roster_spots_slot"
  end

  create_table "users", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.string "email", default: "", null: false
    t.string "encrypted_password", default: "", null: false
    t.string "name"
    t.datetime "remember_created_at"
    t.datetime "reset_password_sent_at"
    t.string "reset_password_token"
    t.datetime "updated_at", null: false
    t.index ["email"], name: "index_users_on_email", unique: true
    t.index ["reset_password_token"], name: "index_users_on_reset_password_token", unique: true
  end

  create_table "waiver_claims", force: :cascade do |t|
    t.integer "bid_amount"
    t.datetime "created_at", null: false
    t.bigint "fantasy_team_id", null: false
    t.bigint "league_id", null: false
    t.bigint "player_id", null: false
    t.integer "priority_rank"
    t.datetime "processed_at"
    t.integer "status", default: 0, null: false
    t.bigint "submitted_by_id", null: false
    t.datetime "updated_at", null: false
    t.datetime "window_closes_at", null: false
    t.index ["fantasy_team_id"], name: "index_waiver_claims_on_fantasy_team_id"
    t.index ["league_id", "fantasy_team_id", "player_id", "status"], name: "idx_waiver_claims_pending_team_player", unique: true, where: "(status = 0)"
    t.index ["league_id", "player_id", "status"], name: "index_waiver_claims_on_league_id_and_player_id_and_status"
    t.index ["league_id", "status", "window_closes_at"], name: "idx_on_league_id_status_window_closes_at_a049511813"
    t.index ["league_id"], name: "index_waiver_claims_on_league_id"
    t.index ["player_id"], name: "index_waiver_claims_on_player_id"
    t.index ["submitted_by_id"], name: "index_waiver_claims_on_submitted_by_id"
    t.check_constraint "bid_amount IS NULL OR bid_amount >= 0", name: "chk_waiver_claims_bid_amount"
    t.check_constraint "priority_rank IS NULL OR priority_rank >= 1", name: "chk_waiver_claims_priority_rank"
    t.check_constraint "status = ANY (ARRAY[0, 1, 2, 3])", name: "chk_waiver_claims_status"
  end

  add_foreign_key "auction_bids", "auction_nominations"
  add_foreign_key "auction_bids", "fantasy_teams"
  add_foreign_key "auction_bids", "users", column: "placed_by_id"
  add_foreign_key "auction_nominations", "drafts"
  add_foreign_key "auction_nominations", "fantasy_teams", column: "nominated_by_team_id"
  add_foreign_key "auction_nominations", "fantasy_teams", column: "winning_fantasy_team_id"
  add_foreign_key "auction_nominations", "players"
  add_foreign_key "auto_pick_queue_entries", "drafts"
  add_foreign_key "auto_pick_queue_entries", "fantasy_teams"
  add_foreign_key "auto_pick_queue_entries", "players"
  add_foreign_key "draft_picks", "drafts"
  add_foreign_key "draft_picks", "fantasy_teams"
  add_foreign_key "draft_picks", "players"
  add_foreign_key "draft_picks", "users", column: "made_by_id"
  add_foreign_key "draft_slots", "drafts"
  add_foreign_key "draft_slots", "fantasy_teams"
  add_foreign_key "drafts", "leagues"
  add_foreign_key "drafts", "users", column: "started_by_id"
  add_foreign_key "elimination_events", "fantasy_teams"
  add_foreign_key "elimination_events", "leagues"
  add_foreign_key "fantasy_teams", "leagues"
  add_foreign_key "fantasy_teams", "users"
  add_foreign_key "league_invites", "leagues"
  add_foreign_key "league_invites", "users", column: "accepted_by_id"
  add_foreign_key "league_invites", "users", column: "inviter_id"
  add_foreign_key "league_memberships", "leagues"
  add_foreign_key "league_memberships", "users"
  add_foreign_key "league_transactions", "fantasy_teams"
  add_foreign_key "league_transactions", "leagues"
  add_foreign_key "league_transactions", "players"
  add_foreign_key "league_transactions", "users", column: "performed_by_id"
  add_foreign_key "nfl_import_runs", "leagues"
  add_foreign_key "nfl_import_runs", "users", column: "performed_by_id"
  add_foreign_key "period_score_snapshots", "leagues"
  add_foreign_key "period_score_snapshots", "users", column: "locked_by_id"
  add_foreign_key "period_scores", "fantasy_teams"
  add_foreign_key "period_scores", "leagues"
  add_foreign_key "player_stat_lines", "nfl_games"
  add_foreign_key "player_stat_lines", "players"
  add_foreign_key "roster_spots", "fantasy_teams"
  add_foreign_key "roster_spots", "leagues"
  add_foreign_key "roster_spots", "players"
  add_foreign_key "roster_spots", "users", column: "added_by_id"
  add_foreign_key "waiver_claims", "fantasy_teams"
  add_foreign_key "waiver_claims", "leagues"
  add_foreign_key "waiver_claims", "players"
  add_foreign_key "waiver_claims", "users", column: "submitted_by_id"
end
