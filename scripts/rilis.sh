#!/usr/bin/env bash
set -euo pipefail

STATE_DIR="${STATE_DIR:-$HOME/.tugas6_state}"
mkdir -p "$STATE_DIR"

ACTIVE_FILE="$STATE_DIR/active_slot"
PREV_FILE="$STATE_DIR/prev_slot"
PORT_BIRU=8081
PORT_HIJAU=8082

if [ ! -f "$ACTIVE_FILE" ]; then
  echo "biru" > "$ACTIVE_FILE"
  echo "biru" > "$PREV_FILE"
fi

stop_slot() {
  local s="$1"
  local pid_file="$STATE_DIR/${s}.pid"
  if [ -f "$pid_file" ]; then
    local pid
    pid=$(cat "$pid_file")
    kill "$pid" 2>/dev/null || true
    rm -f "$pid_file"
  fi
  pkill -f "PORT=$([ "$s" = "biru" ] && echo "$PORT_BIRU" || echo "$PORT_HIJAU") .*server\.py" 2>/dev/null || true
  sleep 0.3
}

start_slot() {
  local s="$1"
  local ver="$2"
  local hmode="$3"
  local port
  [ "$s" = "biru" ] && port="$PORT_BIRU" || port="$PORT_HIJAU"

  stop_slot "$s"
  nohup env SLOT_NAME="$s" APP_VERSION="$ver" HEALTH_MODE="$hmode" PORT="$port" \
    python3 "$PWD/app/server.py" > "$STATE_DIR/${s}.log" 2>&1 &
  echo $! > "$STATE_DIR/${s}.pid"
  sleep 0.5
}

check_health() {
  local port="$1"
  local code
  code=$(curl -s -o /dev/null -w "%{http_code}" "http://127.0.0.1:${port}/health" || echo "000")
  echo "Health check port ${port} -> HTTP ${code}"
  [ "$code" = "200" ]
}

if [ "${1:-}" = "--balik" ]; then
  cur=$(cat "$ACTIVE_FILE")
  prev=$(cat "$PREV_FILE")
  if [ "$cur" = "$prev" ]; then
    prev=$([ "$cur" = "biru" ] && echo "hijau" || echo "biru")
  fi
  echo "$prev" > "$ACTIVE_FILE"
  echo "Rollback selesai: slot aktif sekarang -> $prev"
  exit 0
fi

VERSION="${1:-v1.1.0}"
HEALTH_MODE="${2:-200}"
cur=$(cat "$ACTIVE_FILE")
target=$([ "$cur" = "biru" ] && echo "hijau" || echo "biru")
target_port=$([ "$target" = "biru" ] && echo "$PORT_BIRU" || echo "$PORT_HIJAU")

echo "Menyiapkan rilis versi=${VERSION} ke slot kosong=${target}..."
start_slot "$target" "$VERSION" "$HEALTH_MODE"

if ! check_health "$target_port"; then
  echo "GAGAL sehat pada slot ${target}! Menghentikan slot ${target}; lalu lintas tetap di ${cur}."
  stop_slot "$target"
  exit 1
fi

echo "$cur" > "$PREV_FILE"
echo "$target" > "$ACTIVE_FILE"
echo "Rilis berhasil: slot aktif sekarang -> ${target} (versi=${VERSION})"
