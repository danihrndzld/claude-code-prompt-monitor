#!/usr/bin/env bash
# Lab local: el mismo colector que en OpenShift, escribiendo a ./data/prompts.jsonl.
#   ./lab.sh up     levanta el colector (podman)
#   ./lab.sh logs   muestra los prompts capturados
#   ./lab.sh down   apaga todo
set -euo pipefail
cd "$(dirname "$0")"
IMG=docker.io/otel/opentelemetry-collector-contrib:0.145.0

up() {
  command -v podman >/dev/null || brew install podman
  podman machine inspect >/dev/null 2>&1 || podman machine init
  podman machine info --format '{{.Host.MachineState}}' | grep -q Running || podman machine start
  mkdir -p data && chmod 777 data
  podman rm -f otel-lab >/dev/null 2>&1 || true
  podman run -d --name otel-lab --user 0 -p 4318:4318 \
    -v "$PWD/otel-config.yaml:/etc/otelcol-contrib/config.yaml:ro" -v "$PWD/data:/data" \
    "$IMG" --config /etc/otelcol-contrib/config.yaml >/dev/null
  podman ps --filter name=otel-lab --format 'colector: {{.Status}}  {{.Ports}}'
}

logs() {
  [ -f data/prompts.jsonl ] || { echo "(vacío)"; return; }
  python3 -c '
import json
for l in open("data/prompts.jsonl"):
    for rl in json.loads(l).get("resourceLogs",[]):
        for sl in rl.get("scopeLogs",[]):
            for r in sl.get("logRecords",[]):
                a={x["key"]:list(x["value"].values())[0] for x in r.get("attributes",[])}
                print(a.get("event.timestamp"), a.get("user.email"), a.get("session.id","")[:8], repr(a.get("prompt","<redactado>")[:80]))'
}

down() { podman rm -f otel-lab >/dev/null 2>&1 || true; echo "lab apagado"; }

case "${1:-}" in up) up;; logs) logs;; down) down;; *) sed -n 2,5p "$0";; esac
