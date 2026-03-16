require "rails_helper"

RSpec.describe League, type: :model do
  describe "mode options" do
    it "supports both guillotine and standard league modes" do
      league = described_class.new(name: "Mode Check")

      expect(described_class.elimination_modes.keys).to include("guillotine", "standard")
      expect(league).to be_elimination_mode_guillotine
    end
  end

  describe "draft settings" do
    it "defaults to snake draft with a 90-second timer and $200 budget" do
      league = described_class.new(name: "Draft Defaults")

      expect(league.draft_rounds).to eq(16)
      expect(league.draft_type).to eq("snake")
      expect(league.draft_pick_seconds).to eq(90)
      expect(league.auction_budget).to eq(200)
      expect(league.draft_randomize_order).to be(true)
      expect(league.draft_third_round_reversal).to be(false)
    end

    it "rejects draft rounds outside the supported range" do
      league = described_class.new(name: "Too Many Rounds", draft_rounds: 31)

      expect(league).not_to be_valid
      expect(league.errors[:draft_rounds]).to include("must be less than or equal to 30")
    end

    it "rejects pick timer values below the minimum" do
      league = described_class.new(name: "Fast Draft", draft_pick_seconds: 10)

      expect(league).not_to be_valid
      expect(league.errors[:draft_pick_seconds]).to include("must be greater than or equal to 15")
    end

    it "requires auction budgets in range for auction drafts" do
      league = described_class.new(name: "Auction", draft_type: :auction, auction_budget: 5)

      expect(league).not_to be_valid
      expect(league.errors[:auction_budget]).to include("must be greater than or equal to 10")
    end
  end

  describe "waiver settings" do
    it "defaults to priority claims and a 24-hour window" do
      league = described_class.new(name: "Defaults League")

      expect(league.waiver_claim_mode).to eq("priority")
      expect(league.waiver_window_hours).to eq(24)
    end

    it "rejects waiver windows shorter than one hour" do
      league = described_class.new(name: "Invalid Window", waiver_window_hours: 0)

      expect(league).not_to be_valid
      expect(league.errors[:waiver_window_hours]).to include("must be greater than or equal to 1")
    end

    it "rejects waiver windows longer than one week" do
      league = described_class.new(name: "Too Long", waiver_window_hours: 169)

      expect(league).not_to be_valid
      expect(league.errors[:waiver_window_hours]).to include("must be less than or equal to 168")
    end

    it "accepts supported waiver claim modes" do
      league = described_class.new(name: "FAAB League", waiver_claim_mode: :faab)

      expect(league).to be_valid
    end

    it "rejects auto-process days outside sunday-saturday range" do
      league = described_class.new(name: "Bad Day", waiver_auto_process_day_of_week: 7)

      expect(league).not_to be_valid
      expect(league.errors[:waiver_auto_process_day_of_week]).to include("must be less than or equal to 6")
    end

    it "rejects unsupported waiver schedule time zones" do
      league = described_class.new(name: "Bad Zone", waiver_auto_process_time_zone: "Mars/Phobos")

      expect(league).not_to be_valid
      expect(league.errors[:waiver_auto_process_time_zone]).to include("is not supported")
    end

    it "calculates weekly waiver auto-process due and next run time" do
      now = Time.utc(2026, 3, 18, 7, 10, 0) # Wed 03:10 EDT
      league = described_class.new(
        name: "Auto Waiver",
        auto_process_waivers: true,
        waiver_auto_process_day_of_week: 3,
        waiver_auto_process_hour: 2,
        waiver_auto_process_minute: 0,
        waiver_auto_process_time_zone: "Eastern Time (US & Canada)",
        waiver_last_auto_processed_at: 8.days.ago
      )

      expect(league.waiver_auto_process_due?(at: now)).to be(true)
      expect(league.next_waiver_auto_process_at(at: now)).to eq(now)
      expect(league.waiver_auto_process_schedule_label).to include("Eastern Time (US & Canada)")
    end
  end

  describe "lineup locks" do
    it "locks full-round leagues at period_lock_at" do
      league = described_class.new(
        name: "Round Lock",
        lineup_lock: "full_round_lock",
        period_lock_at: 1.minute.ago
      )

      expect(league.lineup_locked_for?).to be(true)
      expect(league.lineup_lock_status).to eq("Locked")
    end

    it "locks per-player when kickoff has passed" do
      league = described_class.new(name: "Kickoff Lock", lineup_lock: "per_game_kickoff")
      player = Player.new(full_name: "Lamar Jackson", nfl_team: "BAL", position: "QB", kickoff_at: 1.minute.ago)

      expect(league.lineup_locked_for?(player: player)).to be(true)
    end
  end

  describe "period automation" do
    it "defaults to disabled automation with auto-score enabled" do
      league = described_class.new(name: "Period Automation Defaults")

      expect(league.auto_finalize_period).to be(false)
      expect(league.period_auto_finalize_with_auto_score).to be(true)
      expect(league.period_auto_finalize_with_nfl_sync).to be(false)
      expect(league.period_auto_finalize_sync_provider_key).to eq("file")
      expect(league.period_auto_finalize_time_zone).to eq("Eastern Time (US & Canada)")
    end

    it "rejects period auto-finalize days outside sunday-saturday range" do
      league = described_class.new(name: "Bad Period Day", period_auto_finalize_day_of_week: 7)

      expect(league).not_to be_valid
      expect(league.errors[:period_auto_finalize_day_of_week]).to include("must be less than or equal to 6")
    end

    it "rejects unsupported period automation time zones" do
      league = described_class.new(name: "Bad Period Zone", period_auto_finalize_time_zone: "Moon/Base")

      expect(league).not_to be_valid
      expect(league.errors[:period_auto_finalize_time_zone]).to include("is not supported")
    end

    it "rejects unsupported period sync provider keys" do
      league = described_class.new(name: "Bad Sync Provider", period_auto_finalize_sync_provider_key: "ftp")

      expect(league).not_to be_valid
      expect(league.errors[:period_auto_finalize_sync_provider_key]).to include("is not included in the list")
    end

    it "calculates weekly period auto-finalize due and next run time" do
      now = Time.utc(2026, 3, 18, 7, 10, 0) # Wed 03:10 EDT
      league = described_class.new(
        name: "Period Auto Finalize",
        auto_finalize_period: true,
        period_auto_finalize_day_of_week: 3,
        period_auto_finalize_hour: 2,
        period_auto_finalize_minute: 0,
        period_auto_finalize_time_zone: "Eastern Time (US & Canada)",
        period_last_auto_finalized_at: 8.days.ago
      )

      expect(league.period_auto_finalize_due?(at: now)).to be(true)
      expect(league.next_period_auto_finalize_at(at: now)).to eq(now)
      expect(league.period_auto_finalize_schedule_label).to include("Eastern Time (US & Canada)")
    end
  end
end
