# ADR 0001: Home Assistant Container with Docker Compose

- **Status:** Accepted
- **Date:** 2026-12-30

## Context
The system is developed and tested on a workstation (WSL2, x86_64) and will run on a dedicated low-power host (Raspberry Pi or similar, arm64). We want reproducible environments, configuration under version control, and the same artefacts in dev and prod.

The options were Home Assistant OS (an appliance with Supervisor and add-ons), Supervised, Core in a Python venv, and Container.

## Decision
Use **Home Assistant Container** orchestrated by **Docker Compose**. One `compose.yaml` serves both environments, and per-host differences (device paths, TZ, credentials) live in `.env`. Functionality that would be an add-on under HA OS (MQTT broker, Zigbee2MQTT, and so on) runs as a sibling container instead. Image versions are pinned.

## Consequences
- **Upside:** the whole stack is declarative and in git. Dev and prod are identical, and the stack runs on any Docker host. Upgrades are explicit and easy to roll back by changing a tag.
- **Downside:** there's no add-on store or Supervisor. We manage extra services ourselves. Community cards come from the Marketplace integration (ADR 0004). HA's built-in backups cover HA only, so `make backup` covers the rest.
- Hardware-dependent services sit behind Compose profiles so the core stack runs without dongles.
- `network_mode: host` is needed for discovery. On WSL2 this requires mirrored networking to reach LAN devices.
