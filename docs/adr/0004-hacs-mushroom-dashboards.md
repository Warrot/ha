# ADR 0004: YAML dashboards with HACS + Mushroom cards

- **Status:** Accepted
- **Date:** 2026-12-30

## Context
We want a polished, warm-toned dashboard (soft rounded cards, status "chips", a greeting header) that can be changed by editing files in git. The built-in cards can't fully produce that look.

## Decision
- Install **HACS** (the community store) and the **Mushroom** card collection.
- Define dashboards in **YAML mode** (`config/homeassistant/dashboards/*.yaml`) and register them in `configuration.yaml`.
- Style them with a theme file in git (`themes/warm_cream.yaml`), set per view with `theme: warm-cream`.
- Put actions (moods etc.) in scripts in `packages/`, so dashboard cards only call them.
- Keep custom dependencies minimal. Add one, such as card-mod or a navbar card, only when a design need can't be met with theme variables.

## Consequences
- **Upside:** the layout, styling and actions are reviewable and versioned, and changes are made by editing YAML.
- **Downside:** YAML dashboards can't be edited in the HA UI. Use the UI editor to prototype a card, then copy its YAML into the file.
- HACS and its downloads (`custom_components/hacs`, `www/community`) are gitignored runtime state. On a new host, reinstall HACS and the cards listed in the README, or restore from a backup. HACS registers the card resources (storage mode).
- Custom cards can break on HA upgrades, so check the dashboard after each upgrade.
