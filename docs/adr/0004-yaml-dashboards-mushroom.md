# ADR 0004: YAML dashboards with Mushroom cards

- **Status:** Accepted
- **Date:** 2026-12-30

## Context
We want a polished, warm-toned dashboard (soft rounded cards, status "chips", a greeting header) that can be changed by editing files in git. The built-in cards can't fully produce that look.

Community cards used to be installed with HACS. From HA 2026.11, HACS no longer works; HA's built-in **Marketplace** integration (https://www.home-assistant.io/integrations/marketplace) replaces it.

## Decision
- Use the **Mushroom** card collection, installed through the **Marketplace** integration.
- Define dashboards in **YAML mode** (`config/homeassistant/dashboards/*.yaml`) and register them in `configuration.yaml`.
- Style them with a theme file in git (`themes/warm_cream.yaml`), set per view with `theme: warm-cream`.
- Put actions (moods etc.) in scripts in `packages/`, so dashboard cards only call them.
- Keep custom dependencies minimal. Add one only when a design need can't be met with theme variables.

## Consequences
- **Upside:** the layout, styling and actions are reviewable and versioned, and changes are made by editing YAML. The dashboard YAML doesn't depend on how the cards were installed; it only needs the `custom:mushroom-*` card types to be present.
- **Downside:** YAML dashboards can't be edited in the HA UI. Use the UI editor to prototype a card, then copy its YAML into the file.
- Marketplace installs cards into `www/community/` and registers them as dashboard resources automatically. That only works while resources aren't managed in YAML, so we keep it that way. If we ever switch to YAML-managed resources, use `/local/community/...` paths.
- Marketplace content (`www/community/`, `custom_components/`, `custom_templates/`) is gitignored runtime state. On a new host, reinstall the cards listed in the README, or restore from a backup. Marketplace themes share `themes/` with our own theme and shouldn't be committed by accident.
- `www/` must exist when HA starts; `make init` creates it.
- Custom cards can break on HA upgrades, so check the dashboard after each upgrade.
