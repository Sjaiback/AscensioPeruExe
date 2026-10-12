#!/usr/bin/env bash
set -euo pipefail
task_project="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
task_port="${1:-5000}"
if [[ ! "$task_port" =~ ^[0-9]+$ ]] || ((task_port<1024 || task_port>65535)); then
  echo 'Puerto inválido.' >&2; exit 1
fi
export PATH="$HOME/.local/share/ascencio-tools/go1.27.1/go/bin:$PATH"
if ! command -v go >/dev/null; then echo 'Ejecuta primero scripts/install-go-wsl.sh.' >&2; exit 1; fi
task_runtime="$HOME/.local/state/ascencio-erp"
mkdir -p "$task_runtime"
task_env="$task_project/../Backend-Ascencio/.env"
if [[ ! -r "$task_env" ]]; then echo 'No se encontró la configuración local.' >&2; exit 1; fi
# Read only the required values; never source or evaluate the dotenv file.
while IFS='=' read -r task_key task_value || [[ -n "$task_key" ]]; do
  task_value="${task_value%$'\r'}"
  if [[ "$task_value" == \"*\" ]]; then task_value="${task_value:1:-1}"; fi
  case "$task_key" in
    CRM_DATABASE_URL) export DATABASE_URL="$task_value" ;;
    PUBLISH_TOKEN) export ELECTRONICA_PUBLISH_TOKEN="$task_value" ;;
  esac
done < "$task_env"
if [[ -z "${DATABASE_URL:-}" ]]; then echo 'Falta CRM_DATABASE_URL.' >&2; exit 1; fi
export PORT="$task_port"
export ERP_BIND_HOST=127.0.0.1
export ELECTRONICA_PUBLISH_URL=http://127.0.0.1:8080
cd "$task_project"
if python3 -c 'import socket,sys; s=socket.socket(); s.settimeout(1); sys.exit(0 if s.connect_ex(("127.0.0.1",int(sys.argv[1])))==0 else 1)' "$task_port"; then
  echo "El puerto $task_port ya está ocupado. No se detuvo ningún servidor." >&2; exit 1
fi
echo 'Compilando el servidor local de Linux…'
go build -o "$task_runtime/server-$task_port" .
nohup "$task_runtime/server-$task_port" > "$task_runtime/server-$task_port.log" 2>&1 < /dev/null &
task_pid=$!
printf '%s\n' "$task_pid" > "$task_runtime/server-$task_port.pid"
for task_attempt in {1..30}; do
  if curl --fail --silent "http://127.0.0.1:$task_port/productos/nuevo" | grep -q 'yarn-composition-editor'; then
    echo "ERP actualizado listo en http://localhost:$task_port (Linux PID $task_pid)."
    exit 0
  fi
  if ! kill -0 "$task_pid" 2>/dev/null; then echo "El servidor no inició. Revisa $task_runtime/server-$task_port.log" >&2; exit 1; fi
  sleep 1
done
echo "No se pudo verificar el inicio; revisa $task_runtime/server-$task_port.log" >&2
exit 1
