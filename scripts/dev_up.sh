#!/usr/bin/env bash
set -euo pipefail

# ============================================================================
# Script todo-en-uno para levantar Le Groupe Gym (Supabase + Edge Function + Flutter Web)
# Uso: ./scripts/dev_up.sh
# ============================================================================

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT_DIR"

FLUTTER_BIN="${FLUTTER_BIN:-/mnt/datos/programacion/flutter/bin/flutter}"
CHROME_BIN="${CHROME_EXECUTABLE:-/usr/bin/chromium}"
ENV_LOCAL="$ROOT_DIR/supabase/.env.local"
FUNC_PID=""

cleanup() {
  if [[ -n "$FUNC_PID" ]] && kill -0 "$FUNC_PID" 2>/dev/null; then
    echo ""
    echo "Deteniendo Edge Function auth-alumno (PID $FUNC_PID)..."
    kill "$FUNC_PID" 2>/dev/null || true
  fi
}
trap cleanup EXIT INT TERM

echo "1/4 Verificando Docker..."
if ! docker info >/dev/null 2>&1; then
  echo "ERROR: Docker no está corriendo. Inicialo y volvé a ejecutar ./scripts/dev_up.sh"
  exit 1
fi

echo "2/4 Verificando Supabase local..."
if ! curl -sf http://127.0.0.1:54321/rest/v1/ >/dev/null 2>&1; then
  echo "    Iniciando stack de Supabase..."
  supabase start
fi

if [[ ! -f "$ENV_LOCAL" ]]; then
  echo "JWT_SECRET=super-secret-jwt-token-with-at-least-32-characters-long" > "$ENV_LOCAL"
fi

echo "3/4 Levantando Edge Function auth-alumno..."
docker rm -f supabase_edge_runtime_le-groupe-gym >/dev/null 2>&1 || true
supabase functions serve auth-alumno --no-verify-jwt --env-file "$ENV_LOCAL" >/tmp/le_groupe_auth_fn.log 2>&1 &
FUNC_PID=$!

for i in $(seq 1 30); do
  if curl -sf -X OPTIONS http://127.0.0.1:54321/functions/v1/auth-alumno >/dev/null 2>&1; then
    echo "    auth-alumno lista en http://127.0.0.1:54321/functions/v1/auth-alumno"
    break
  fi
  if [[ "$i" -eq 30 ]]; then
    echo "ERROR: auth-alumno no respondió a tiempo. Revisá /tmp/le_groupe_auth_fn.log"
    exit 1
  fi
  sleep 1
done

echo "4/4 Iniciando Flutter Web en Chromium..."
CHROME_EXECUTABLE="$CHROME_BIN" "$FLUTTER_BIN" run -d chrome "$@"
