#!/usr/bin/env bash
set -eu

for name in infra prometheus grafana immich netbird caddy envoy-gateway mikopbx snmp-exporter sflow-rt deadman uptime-kuma nijiiro; do
  nix build ".#$name" -o "out/$name.yaml"
done
