# Fantasy Football Guillotine Platform

Rails 8 + Ruby 4 starter app for a fantasy football platform with Guillotine rules.

## Stack

- Ruby `4.0.1`
- Rails `8.1.x`
- PostgreSQL
- Turbo + Stimulus (Hotwire)
- Tailwind CSS (`tailwindcss-rails`)
- Devise (authentication)
- Pundit (authorization)
- RSpec (testing)
- RuboCop Rails Omakase + RuboCop RSpec (style guide enforcement)

## Current MVP Features

- League creation with Guillotine settings.
- Supports `regular_season` and `nfl_playoffs` phase.
- Team management per league.
- Period score entry for active teams.
- League roles:
  - `commissioner` can manage teams, scores, and eliminations.
  - `member` has read-only league access.
- Invite flow:
  - Commissioners can create invite links by email.
  - Invited user accepts link and joins league as `member`.
- Guillotine elimination engine:
  - Eliminates lowest scoring team(s) per period.
  - Supports tie-breakers.
  - Logs elimination events.
  - Advances to next period label.
- NFL data import:
  - Commissioner-only "Sync NFL Week" action on league page.
  - Runs in a background job and updates import status live with Turbo Streams.
  - Imports NFL games and player stat lines.
  - Persists import run history (status, counts, warnings, and actor).
  - Supports provider selection (`file` or `http_json`).
  - Can auto-calculate period scores immediately after successful sync.
  - Failed runs show reason badges and can be retried from the import log.
- Auto scoring from imported stats:
  - Commissioner can auto-calculate period scores from imported NFL stat lines.
  - Saves starters into `points` and bench players into `bench_points`.
  - Works per selected `season_year` + `week_label`.
- Waiver automation:
  - League-level toggle and weekly schedule (day + hour + minute) for auto-processing waivers.
  - Per-league timezone support (e.g. Wednesday 2:00 AM in that league's local time).
  - Scheduled background run via `Waivers::AutoProcessJob`.
  - League page shows last run result and next scheduled run.

## Setup

```bash
bundle install
bin/rails db:create db:migrate
bin/dev
```

Then open [http://localhost:3000](http://localhost:3000).

## Styling

- Tailwind entrypoint: `app/assets/tailwind/application.css`
- Build once: `bin/rails tailwindcss:build`
- Watch in development: `bin/dev` (runs Rails + Tailwind watcher)

## Testing

```bash
bin/rails db:prepare
bundle exec rspec
```

## Style Guide

This app follows Rails Omakase style conventions with RuboCop, plus RSpec-specific cops:

```bash
bin/rubocop
```

See [STYLEGUIDE.md](STYLEGUIDE.md) for team conventions.

## Notes

- In this environment, network access to `rubygems.org` may be blocked, so `bundle install` can fail unless network access is available.
- Production recurring jobs are configured in `config/recurring.yml`.

## NFL Sync Provider Config

By default, sync uses the local file provider:

```bash
export NFL_PROVIDER=file
export NFL_FILE_PATH_TEMPLATE="tmp/nfl/%{season_year}_%{week_slug}.json"
```

For an HTTP JSON endpoint provider:

```bash
export NFL_PROVIDER=http_json
export NFL_HTTP_ENDPOINT_TEMPLATE="https://example.com/nfl/%{season_year}/weeks/%{encoded_week_label}"
export NFL_HTTP_API_KEY="your-api-key" # optional
```
