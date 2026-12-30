# ADR 0003: Keep the Hue Bridge for Zigbee lighting

- **Status:** Accepted
- **Date:** 2026-12-30
- **Amends:** [ADR 0002](0002-mqtt-backbone.md) (Zigbee via Zigbee2MQTT)

## Context
The existing Zigbee devices are Philips Hue and IKEA bulbs, already paired to a Philips Hue Bridge. The bridge is a Zigbee coordinator itself. ADR 0002 assumed a USB coordinator with Zigbee2MQTT.

## Decision
Integrate the existing bridge using HA's built-in **Philips Hue** integration. It runs locally over the LAN with push updates. Don't introduce a USB coordinator or Zigbee2MQTT for now. The `zigbee` Compose profile stays in place but unused.

## Consequences
- **Upside:** no new hardware, no re-pairing, and the Hue app and bridge automations keep working. It's also the best-supported path for Hue features such as scenes and entertainment areas.
- **Downside:** the bridge supports third-party devices poorly. Non-Hue sensors, remotes and plugs often don't pair or aren't exposed to HA.
- **Trigger to revisit:** when we want Zigbee devices the bridge can't handle, add a USB coordinator with Zigbee2MQTT (the `zigbee` profile) as a second, separate Zigbee network. Hue lights can stay on the bridge or be migrated later.
- The Hue integration is configured in the UI and stored in `.storage`, so it's covered by backups, not git.
