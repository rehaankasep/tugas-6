#!/usr/bin/env bash
set -euo pipefail

STATE_DIR="${HOME}/.tugas6_state"
mkdir -p "$STATE_DIR"
ACTIVE_FILE="${STATE_DIR}/active_slot"
PREV_FILE="${STATE_DIR}/prev_slot"

if [ ! -f "$ACTIVE_FILE" ]; then
  echo "biru" > "$ACTIVE_FILE"
fi

# NGINX_SWITCH=1 mengalihkan trafik Nginx (butuh sudo dan ansible/server.yml).
NGINX_SWITCH="${NGINX_SWITCH:-0}"
UPSTREAM_FILE="/etc/nginx/kuis-upstream.conf"

port_slot() { [ "$1" = "biru" ] && echo "8081" || echo "8082"; }

cek_sehat() {
  curl -s -o /dev/null -w "%{http_code}" --max-time 3 "http://127.0.0.1:$1/health" || true
}

alihkan_nginx() {
  [ "$NGINX_SWITCH" = "1" ] || return 0
  local lama
  lama=$(cat "$UPSTREAM_FILE")
  echo "upstream kuis_aktif { server 127.0.0.1:$(port_slot "$1"); }" | sudo tee "$UPSTREAM_FILE" >/dev/null
  if sudo nginx -t -q && sudo nginx -s reload; then
    echo "Nginx dialihkan ke slot $1"
  else
    echo "$lama" | sudo tee "$UPSTREAM_FILE" >/dev/null
    echo "GAGAL mengalihkan Nginx; konfigurasi lama dipulihkan." >&2
    return 1
  fi
}

if [ "${1:-}" = "--balik" ]; then
  CURRENT=$(cat "$ACTIVE_FILE")
  TARGET=$([ "$CURRENT" = "biru" ] && echo "hijau" || echo "biru")
  if [ -f "$PREV_FILE" ]; then
    TARGET=$(cat "$PREV_FILE")
  fi
  if [ "$NGINX_SWITCH" = "1" ] && [ "$(cek_sehat "$(port_slot "$TARGET")")" != "200" ]; then
    echo "Rollback dibatalkan: slot ${TARGET} tidak sehat."
    exit 1
  fi
  alihkan_nginx "$TARGET"
  echo "$CURRENT" > "$PREV_FILE"
  echo "$TARGET" > "$ACTIVE_FILE"
  echo "Rollback selesai: slot aktif sekarang -> $TARGET"
  exit 0
fi

VERSION="${1:?Gunakan: ./scripts/rilis.sh <versi> [200|500] atau ./scripts/rilis.sh --balik}"
MODE_SEHAT="${2:-200}"
CURRENT=$(cat "$ACTIVE_FILE")
TARGET=$([ "$CURRENT" = "biru" ] && echo "hijau" || echo "biru")
PORT=$(port_slot "$TARGET")

echo "Menyiapkan rilis versi=${VERSION} ke slot kosong=${TARGET}..."

if [ -f "${STATE_DIR}/${TARGET}.pid" ]; then
  OLD_PID=$(cat "${STATE_DIR}/${TARGET}.pid")
  kill "$OLD_PID" 2>/dev/null || true
fi

HEALTH_MODE="$MODE_SEHAT" PORT="$PORT" SLOT_NAME="$TARGET" APP_VERSION="$VERSION" nohup python3 app/server.py > "${STATE_DIR}/${TARGET}.log" 2>&1 &
NEW_PID=$!
echo "$NEW_PID" > "${STATE_DIR}/${TARGET}.pid"
sleep 0.6

HTTP_CODE=$(cek_sehat "$PORT")
echo "Health check port ${PORT} -> HTTP ${HTTP_CODE}"

if [ "$HTTP_CODE" != "200" ]; then
  kill "$NEW_PID" 2>/dev/null || true
  rm -f "${STATE_DIR}/${TARGET}.pid"
  echo "GAGAL sehat pada slot ${TARGET}! Menghentikan slot ${TARGET}; lalu lintas tetap di ${CURRENT}."
  exit 1
fi

alihkan_nginx "$TARGET"
echo "$CURRENT" > "$PREV_FILE"
echo "$TARGET" > "$ACTIVE_FILE"
echo "Rilis berhasil: slot aktif sekarang -> ${TARGET} (versi=${VERSION})"
