# Style Guide

This project uses a "Rails-first" style guide:

- `rubocop-rails-omakase` as the base style preset.
- `rubocop-rspec` for RSpec-specific conventions.
- New cops enabled by default for up-to-date rules.
- Tailwind CSS with a small component layer in `app/assets/tailwind/application.css`.

## Commands

- Lint everything: `bin/rubocop`
- Run specs: `bundle exec rspec`
- Build Tailwind: `bin/rails tailwindcss:build`

## Test Conventions

- Use request specs for controller endpoints.
- Use service specs for domain/service objects.
- Keep specs behavior-focused and readable.
- Prefer fixture-backed setup for now (under `spec/fixtures`).

## RSpec Conventions

- Use `describe "#method_name"` for instance methods.
- Keep one expectation theme per example.
- Use clear example names that describe expected behavior.
- Prefer `change` matchers for create/update side effects.

## CSS Conventions

- Prefer Tailwind utility classes in views.
- Keep reusable UI primitives in the Tailwind component layer (`@layer components`).
- Use semantic wrapper classes for repeated patterns (`card`, `button`, `meta`, etc.).
