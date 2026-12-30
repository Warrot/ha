SHELL := /bin/bash
.DEFAULT_GOAL := help

-include .env
export

COMPOSE        := docker compose
HA_CONFIG      := $(CURDIR)/config/homeassistant
YAMLLINT_IMAGE ?= cytopia/yamllint:latest
TOOLS_IMAGE    ?= alpine:3.21

.PHONY: help init up up-zigbee down restart logs ps pull check lint mqtt-user backup

help: ## Show available targets
	@grep -E '^[a-zA-Z_-]+:.*?## ' $(MAKEFILE_LIST) | awk 'BEGIN {FS = ":.*?## "}; {printf "  \033[36m%-12s\033[0m %s\n", $$1, $$2}'

init: ## Create local files (.env, secrets) from *.example templates if missing
	@for pair in \
	  ".env.example:.env" \
	  "config/homeassistant/secrets.example.yaml:config/homeassistant/secrets.yaml" \
	  "config/zigbee2mqtt/configuration.example.yaml:config/zigbee2mqtt/configuration.yaml"; do \
	  src=$${pair%%:*}; dst=$${pair##*:}; \
	  if [ -f "$$dst" ]; then echo "exists:  $$dst"; else cp "$$src" "$$dst" && echo "created: $$dst"; fi; \
	done
	@mkdir -p config/mosquitto/data config/homeassistant/www
	@echo "Next: edit .env (MQTT_PASSWORD!), then run 'make mqtt-user'."

up: ## Start core stack (Home Assistant + Mosquitto)
	$(COMPOSE) up -d

up-zigbee: ## Start core stack + Zigbee2MQTT (requires dongle at ZIGBEE_DEVICE)
	$(COMPOSE) --profile zigbee up -d

down: ## Stop all services (all profiles)
	$(COMPOSE) --profile '*' down

restart: ## Restart Home Assistant
	$(COMPOSE) restart homeassistant

logs: ## Follow logs (optionally: make logs s=homeassistant)
	$(COMPOSE) --profile '*' logs -f --tail=100 $(s)

ps: ## Show service status/health
	$(COMPOSE) --profile '*' ps

pull: ## Pull the pinned images from .env
	$(COMPOSE) --profile '*' pull

check: ## Validate Home Assistant configuration
	docker run --rm -v "$(HA_CONFIG)":/config --entrypoint python "$(HA_IMAGE)" \
	  -m homeassistant --script check_config -c /config

lint: ## Lint all YAML files
	docker run --rm -v "$(CURDIR)":/data -w /data "$(YAMLLINT_IMAGE)" --strict .

mqtt-user: ## (Re)generate Mosquitto password file from MQTT_USER/MQTT_PASSWORD in .env
	@test -n "$(MQTT_USER)" -a -n "$(MQTT_PASSWORD)" || { echo "Set MQTT_USER and MQTT_PASSWORD in .env"; exit 1; }
	@docker run --rm -e MQTT_USER -e MQTT_PASSWORD -v "$(CURDIR)/config/mosquitto":/out "$(MOSQUITTO_IMAGE)" \
	  sh -c 'rm -f /out/passwd && mosquitto_passwd -c -b /out/passwd "$$MQTT_USER" "$$MQTT_PASSWORD" \
	         && chown 1883:1883 /out/passwd && chmod 0600 /out/passwd'
	@echo "Wrote config/mosquitto/passwd for user '$(MQTT_USER)'. Restart mosquitto if running."

backup: ## Tarball config/ (incl. runtime state) into backups/
	@mkdir -p backups
	@ts=$$(date +%Y%m%d-%H%M%S); \
	docker run --rm -v "$(CURDIR)":/src:ro -v "$(CURDIR)/backups":/backups "$(TOOLS_IMAGE)" \
	  sh -c "tar -czf /backups/ha-config-$$ts.tar.gz -C /src config .env && chown $$(id -u):$$(id -g) /backups/ha-config-$$ts.tar.gz"; \
	echo "Created backups/ha-config-$$ts.tar.gz (contains secrets — store securely)"
