# Home Assistant stack

Config-as-code Home Assistant setup running as Docker containers. Developed locally (WSL2) and deployed unchanged to a dedicated host (Raspberry Pi 4/5 or similar, arm64).

| Service        | Purpose                                  | Port | Profile  |
|----------------|------------------------------------------|------|----------|
| homeassistant  | Home Assistant Core                      | 8123 | (core)   |
| mosquitto      | MQTT broker (auth required)              | 1883 | (core)   |
| zigbee2mqtt    | Zigbee coordinator → MQTT bridge + UI    | 8080 | `zigbee` (not used yet) |

Zigbee lights (Hue + IKEA) currently run on the existing **Philips Hue Bridge**, through HA's built-in Hue integration. Zigbee2MQTT is only needed once we add a USB coordinator for devices the bridge can't handle (see ADR 0003).

Architecture decisions are in [docs/adr/](docs/adr/).

## Quick start

```bash
make init        # creates .env, secrets.yaml, Z2M config from *.example templates
$EDITOR .env     # set TZ and MQTT_PASSWORD at minimum
make mqtt-user   # writes the Mosquitto password file from .env
make check       # validate HA config
make up          # start HA + Mosquitto
make ps          # wait for "healthy"
```

Open http://localhost:8123 and complete onboarding. Then add the **MQTT** integration in the UI: broker `localhost`, port `1883`, using the credentials from `.env`.

With a Zigbee dongle attached: set `ZIGBEE_DEVICE` in `.env` (and `serial.adapter` in `config/zigbee2mqtt/configuration.yaml`), then run `make up-zigbee`. The Z2M UI is at http://localhost:8080.

Run `make help` to see all targets.

## Dashboards (Mushroom cards)

The **Home** dashboard (`config/homeassistant/dashboards/home.yaml`) uses the theme `themes/warm_cream.yaml` and these community frontend cards:

| Frontend card | Used for |
|---|---|
| Mushroom (`piitaya/lovelace-mushroom`) | greeting/clock, chips, moods, light cards |
| button-card (`custom-cards/button-card`) | weather, speaker, car + electricity cards (fully custom layout) |

Marketplace **integrations** used (configured in the UI): **Energi Data Service** (`MTrab/energidataservice`), which provides `sensor.energi_data_service` for electricity prices.

Built-in integrations the dashboard uses: Met.no (weather), Philips Hue, Renault and **Sonos**. The Speaker card controls `media_player.bathroom_bathroom`. Its radio presets are **Sonos favourites** ("DR P8", "DR P6"), listed in `packages/media.yaml` and in the `speaker` template in the dashboard.

Community cards are installed with HA's built-in **Marketplace** (HA 2026.11+, replaces HACS; [docs](https://www.home-assistant.io/integrations/marketplace)). It needs no setup. One-time steps on each host:

1. Make sure `config/homeassistant/www/` existed when HA started (`make init` creates it). Otherwise Marketplace raises a repair asking you to restart first.
2. Go to **Settings → Marketplace** and accept the community-content warning (first time only).
3. Search for **Mushroom** and **button-card**, open each one, select **Install**, and confirm the version.
4. Reload the browser (Ctrl+Shift+R), then click **Home** in the sidebar.

Marketplace downloads cards to `www/community/` and registers them as dashboard resources automatically, because we don't manage resources in YAML. Updates appear under **Settings → Updates**.

Where Marketplace puts things, and how git treats them:

| Content | Folder | Git |
|---|---|---|
| Dashboard cards | `www/community/` | ignored |
| *Our own images* (e.g. car picture) | `www/images/` → `/local/images/...` | committed |
| Integrations | `custom_components/` | ignored |
| Templates | `custom_templates/` | ignored |
| Themes | `themes/` | shared with our own themes. Don't commit Marketplace themes unless you mean to |

All Marketplace content is runtime state. On a new host, reinstall it from the table at the top of this section, or restore a backup.

After editing dashboard YAML, refresh the browser. After editing `configuration.yaml`, themes or packages, run `make check`, then either `make restart` or reload from Developer tools → YAML.

## Repository layout

```
compose.yaml                 services; hardware services behind profiles
.env.example                 image versions, TZ, device paths, MQTT creds (copy → .env)
Makefile                     day-to-day commands
config/homeassistant/
  configuration.yaml         small core config
  packages/<domain>.yaml     one file per domain (heating, lighting, ...)
  dashboards/*.yaml          YAML dashboards (registered in configuration.yaml)
  themes/*.yaml              frontend themes
  automations|scripts|scenes.yaml   written by the HA UI editors; committed
config/mosquitto/            broker config (passwd is generated)
config/zigbee2mqtt/          configuration.example.yaml template
docs/adr/                    architecture decision records
```

## What goes in git and what doesn't

- **Committed:** YAML we write, `*.example` templates, compose, docs.
- **Ignored (secrets):** `.env`, `secrets.yaml`, `config/mosquitto/passwd`.
- **Ignored (runtime state):** `config/homeassistant/.storage/` (UI-configured integrations, users, dashboards), databases, logs, Mosquitto data, Zigbee2MQTT's live `configuration.yaml` (it holds the generated network key and is rewritten by Z2M) and its device database.

Runtime state is protected by **backups**, not git. Use `make backup` for a tarball, and turn on HA's built-in backups (Settings → System → Backups).

> Backup tarballs contain secrets and the Zigbee network key. Store them securely and off the host.

## Conventions

- **Pinned images.** Versions live in `.env.example`. Upgrade one at a time: bump the tag, run `make pull check up`, test, then commit. Read the HA release notes first, because they list breaking changes.
- **Packages over a monolith.** New functionality goes in `packages/<domain>.yaml`, which keeps a domain's helpers, sensors and automations together.
- **MQTT as the backbone.** Device bridges (Zigbee, RF floor heating) publish to MQTT, so HA logic doesn't depend on the transport. See ADR 0002.
- **Secrets:** use `!secret key` in HA YAML. Never put credentials directly in committed files.
- Run `make lint check` before committing.

## Local development on WSL2

- **Discovery:** `network_mode: host` attaches to the WSL VM, not your LAN, so mDNS/SSDP auto-discovery of real devices won't work by default. To fix it, enable mirrored networking in `%UserProfile%\.wslconfig`:
  ```ini
  [wsl2]
  networkingMode=mirrored
  ```
  then run `wsl --shutdown`. Devices you add manually by IP work either way.
- **USB dongles (Zigbee/RF):** WSL needs [usbipd-win](https://github.com/dorssel/usbipd-win). In an admin PowerShell, run `usbipd list`, then `usbipd bind --busid <id>`, then `usbipd attach --wsl --busid <id>`. The device then shows up as `/dev/ttyUSB0` or `/dev/ttyACM0` in WSL.

## Deploying to the Pi (outline)

1. Use 64-bit Raspberry Pi OS Lite or Debian, and **boot from SSD**. The recorder database wears out SD cards.
2. Install Docker Engine and the compose plugin. Give the dongle a stable path: `ls /dev/serial/by-id/`.
3. `git clone` this repo, then `make init`. Copy `.env` and `secrets.yaml` over securely, or restore them from a backup.
4. Set `ZIGBEE_DEVICE=/dev/serial/by-id/...`, then run `make mqtt-user up-zigbee`.
5. To migrate state from dev, restore a `make backup` tarball, or an HA backup through the UI.
6. Things not in git that a fresh clone lacks (a backup restore covers them):
   - Marketplace items (Mushroom, button-card, SpotifyPlus + card): reinstall via Settings → Marketplace.
   - `config/homeassistant/.storage/spotifyplus_tokens.json`: the Spotify Desktop token for waking the Sonos (see SpotifyPlus wiki, "Spotify Desktop Player Authentication Configuration"). Secret, never commit.
7. In `packages/media.yaml`, remove `advertise_addr`. It's the Windows LAN IP and only needed under WSL.

## Open items / known issues

Tracked here until they're resolved. Remove each item once it's done.

- [x] **First run verified** on a second machine: images pull, HA onboarding works, MQTT pub/sub and the HA MQTT integration work, and the package helpers load.
- [x] **Image tags** in `.env.example` confirmed working.
- [ ] **Corporate dev machine can't pull images.** Container registries (`registry-1.docker.io`, `ghcr.io`, `quay.io`) are blocked there: the TLS handshake is reset, while other HTTPS sites work. Run the stack on another machine or the Pi for now. Fix options are below.
- [ ] **Pin `YAMLLINT_IMAGE`** in the Makefile. It currently uses `:latest`; check the pulled version with `docker run --rm cytopia/yamllint --version`.
- [x] **WSL2 discovery:** enable mirrored networking to discover real LAN devices (see "Local development on WSL2").
- [x] **Sonos live updates on WSL2:** solved with mirrored networking, inbound TCP 1400 allowed in the Windows firewall, and `advertise_addr` set to the Windows LAN IP in `packages/media.yaml`. Remove `advertise_addr` on the Pi.
- [ ] **WSL2 USB:** install `usbipd-win` before testing the Zigbee/RF dongles.
- [ ] **Pi:** boot from an SSD, not an SD card.
- [x] **First commit** of the scaffold.

### Registry access workaround

Docker Hub content is also served by Google's public mirror (`mirror.gcr.io`), which *is* reachable from the dev machine. If you're allowed to use it (check first if the block is company policy):

1. Add the mirror to `/etc/docker/daemon.json`:
   ```json
   { "registry-mirrors": ["https://mirror.gcr.io"] }
   ```
   then run `sudo systemctl restart docker`.
2. Point `HA_IMAGE` at the Docker Hub copy instead of ghcr.io: `HA_IMAGE=homeassistant/home-assistant:<tag>`. The mirror only covers Docker Hub, not ghcr.io.

The proper fix is to get `registry-1.docker.io`, `ghcr.io` and `production.cloudflare.docker.com` allow-listed. The Pi on your home network won't have this problem.

## Roadmap

- [x] Add the Philips Hue integration (bridge + Hue/IKEA bulbs)
- [x] Dashboards: first "Home" dashboard (weather, moods, lights)
- [ ] Dashboards: room views + bottom navigation bar, once there are more rooms/devices
- [ ] RF floor-heating bridge (`rf` profile), with per-zone `generic_thermostat` in `packages/heating.yaml`
- [ ] NFC tags
- [ ] CI (lint + config check), Renovate for image bumps
- [ ] Pi provisioning automation
