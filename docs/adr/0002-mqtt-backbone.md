# ADR 0002: MQTT as the device integration backbone

- **Status:** Accepted. The Zigbee part is amended by [ADR 0003](0003-hue-bridge-for-zigbee-lights.md): lights stay on the Hue Bridge for now.
- **Date:** 2026-12-30

## Context
Devices will arrive over several transports: Zigbee (USB coordinator), Wi-Fi/cloud integrations, and RF for floor heating. The RF hardware isn't chosen yet; it could be a USB RF dongle or an Arduino-based controller. We don't want HA logic (thermostats, automations, dashboards) to depend on that choice.

## Decision
Run a **Mosquitto** broker with authentication enabled, even though the system is LAN-only. Bridges translate their transport to MQTT:

- Zigbee goes through **Zigbee2MQTT** rather than HA's built-in ZHA. Z2M has broader device support and its own UI, and it can be restarted or upgraded independently of HA.
- RF floor heating will go through a bridge (e.g. OpenMQTTGateway, RFLink, ESPHome, or custom Arduino serial→MQTT firmware) that publishes per-zone temperature and actuator state, ideally using HA MQTT discovery.
- HA consumes these through the MQTT integration. Each heating zone is wrapped in a `generic_thermostat`.

Wi-Fi/cloud devices keep using their native HA integrations.

## Consequences
- **Upside:** transports can be swapped without changing HA logic. Bridges can be tested on their own (for example with `mosquitto_sub`), and MQTT is easy to observe while debugging.
- **Downside:** more moving parts, and the broker becomes a central dependency. Compose healthchecks and `depends_on` handle start-up order.
- MQTT credentials are defined once in `.env`. The HA MQTT integration is configured in the UI because HA no longer supports YAML broker config, so those credentials live in `.storage` and are covered by backups.
