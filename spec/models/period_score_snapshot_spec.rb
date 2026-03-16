require "rails_helper"

RSpec.describe PeriodScoreSnapshot, type: :model do
  fixtures :all

  it "is valid with required attributes" do
    snapshot = build_snapshot

    expect(snapshot).to be_valid
  end

  it "enforces unique period labels per league" do
    build_snapshot.save!
    duplicate = build_snapshot

    expect(duplicate).not_to be_valid
    expect(duplicate.errors[:period_label]).to include("has already been taken")
  end

  it "requires season year to be 2000 or later" do
    snapshot = build_snapshot(season_year: 1999)

    expect(snapshot).not_to be_valid
    expect(snapshot.errors[:season_year]).to include("must be greater than or equal to 2000")
  end

  def build_snapshot(attributes = {})
    described_class.new(
      {
        league: leagues(:one),
        locked_by: users(:one),
        period_label: "Week 2",
        season_year: 2026,
        week_label: "Week 2",
        source: "manual",
        scoring_rules: { "passing_yards_per_point" => "25.0" },
        locked_at: Time.current
      }.merge(attributes)
    )
  end
end
