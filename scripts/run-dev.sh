#!/usr/bin/env bash
# run-dev.sh — developer runner for User Service (backend + frontend)
# Usage:
#   ./scripts/run-dev.sh start    # prepare environment and run backend + frontend
#   ./scripts/run-dev.sh stop     # stop background processes
#   ./scripts/run-dev.sh status   # show PIDs and health URLs
#   ./scripts/run-dev.sh logs     # tail logs
#   ./scripts/run-dev.sh docker   # use docker-compose.dev.yml (optional)
#
# Place this at repo root (or update paths below). Meant for local dev convenience.

set -euo pipefail
IFS=$'\n\t'

### CONFIG — edit if your repo layout differs
ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
BACKEND_DIR="$ROOT_DIR/"
FRONTEND_DIR="$ROOT_DIR/frontend"
PYTHON_BIN="python3.13"
VENV_DIR="$BACKEND_DIR/.venv"
ENV_FILE="$BACKEND_DIR/.env"
ENV_EXAMPLE="$BACKEND_DIR/.env.example"
DATA_DIR="$BACKEND_DIR/data"
BACKEND_LOG="$BACKEND_DIR/logs/backend.log"
FRONTEND_LOG="$FRONTEND_DIR/logs/frontend.log"
BACKEND_PID="$BACKEND_DIR/tmp/backend.pid"
FRONTEND_PID="$FRONTEND_DIR/tmp/frontend.pid"
UVICORN_HOST="127.0.0.1"
UVICORN_PORT="${UVICORN_PORT:-8001}"   # override with env if needed
VITE_PORT="${VITE_PORT:-5173}"

# colors
GREEN="\033[1;32m"
YELLOW="\033[1;33m"
RED="\033[1;31m"
BLUE="\033[1;34m"
RESET="\033[0m"

# helpers
info(){ echo -e "${BLUE}[INFO]${RESET} $*"; }
ok(){ echo -e "${GREEN}[OK]${RESET} $*"; }
warn(){ echo -e "${YELLOW}[WARN]${RESET} $*"; }
err(){ echo -e "${RED}[ERROR]${RESET} $*"; }

ensure_dir() {
  [ -d "$1" ] || mkdir -p "$1"
}

check_cmd() {
  if ! command -v "$1" >/dev/null 2>&1; then
    err "Missing required executable: $1"
    return 1
  fi
  return 0
}

# environment checks
check_environment() {
  info "Checking environment..."

  # python
  if ! check_cmd "$PYTHON_BIN"; then
    err "Please install Python 3.13 and ensure '$PYTHON_BIN' is on PATH (or edit the script to match your python)."
    exit 1
  fi
  PY_V="$($PYTHON_BIN -c 'import sys; print(".".join(map(str, sys.version_info[:3])))')"
  info "Python detected: $PY_V"

  # node + npm
  if ! check_cmd node || ! check_cmd npm; then
    warn "Node/npm not found — frontend steps will fail. Install Node (v18+) and npm."
  else
    NODE_V="$(node -v)"
    NPM_V="$(npm -v)"
    info "Node: $NODE_V, npm: $NPM_V"
  fi

  # docker optional
  if check_cmd docker && check_cmd docker-compose; then
    info "Docker and docker-compose available (optional)."
  else
    warn "Docker or docker-compose not found (optional)."
  fi
  ok "Environment check complete."
}

# prepare backend: venv, pip install, env, data dir
prepare_backend() {
  info "Preparing backend environment in: $BACKEND_DIR"

  ensure_dir "$BACKEND_DIR/logs"
  ensure_dir "$BACKEND_DIR/tmp"
  ensure_dir "$DATA_DIR"

  # create venv if missing
  if [ ! -d "$VENV_DIR" ]; then
    info "Creating virtualenv..."
    "$PYTHON_BIN" -m venv "$VENV_DIR"
    ok "Virtualenv created at $VENV_DIR"
  fi

  # activate venv for pip installs
  # shellcheck disable=SC1090
  source "$VENV_DIR/bin/activate"

  # pip install if requirements changed or if first run
  if [ -f "$BACKEND_DIR/requirements.txt" ]; then
    info "Installing Python requirements (may take a moment)..."
    pip install --upgrade pip setuptools wheel >/dev/null
    pip install -r "$BACKEND_DIR/requirements.txt"
    ok "Python dependencies installed."
  else
    warn "No requirements.txt found in $BACKEND_DIR"
  fi

  # prepare .env
  if [ ! -f "$ENV_FILE" ] && [ -f "$ENV_EXAMPLE" ]; then
    info "Copying .env.example -> .env"
    cp "$ENV_EXAMPLE" "$ENV_FILE"
    ok ".env created. Please edit $ENV_FILE if you want to change secrets."
  fi

  # ensure data dir is writable
  chmod -R a+rw "$DATA_DIR" || warn "Could not chmod $DATA_DIR (you may need sudo)."

  ok "Backend prepared."
}

# run backend with uvicorn in background
start_backend() {
  info "Starting backend (uvicorn)..."

  source "$VENV_DIR/bin/activate"

  if [ -f "$ENV_FILE" ]; then
    set -a
    . "$ENV_FILE"
    set +a
  fi

  ensure_dir "$(dirname "$BACKEND_LOG")"
  ensure_dir "$(dirname "$BACKEND_PID")"

  # If already running
  if [ -f "$BACKEND_PID" ]; then
    PID=$(cat "$BACKEND_PID")
    if kill -0 "$PID" 2>/dev/null; then
      warn "Backend already running."
      return
    else
      rm -f "$BACKEND_PID"
    fi
  fi

  # 👇 FIX — switch to backend working directory
  cd "$BACKEND_DIR"

  nohup "$VENV_DIR/bin/uvicorn" app.main:app \
    --host "$UVICORN_HOST" \
    --port "$UVICORN_PORT" \
    --reload > "$BACKEND_LOG" 2>&1 &

  echo $! > "$BACKEND_PID"

  # 👇 return to root
  cd "$ROOT_DIR"

  ok "Backend started."
}

# prepare frontend: npm install
prepare_frontend() {
  info "Preparing frontend (Vite + React) in: $FRONTEND_DIR"
  ensure_dir "$FRONTEND_DIR/logs"
  ensure_dir "$FRONTEND_DIR/tmp"

  if ! command -v npm >/dev/null 2>&1; then
    warn "npm not found — frontend will not be installed or started."
    return
  fi

  pushd "$FRONTEND_DIR" >/dev/null
  if [ ! -d "node_modules" ]; then
    info "Installing frontend dependencies..."
    npm install
    ok "Frontend deps installed."
  else
    info "node_modules exists — skipping npm install. (Delete node_modules to force reinstall)"
  fi
  popd >/dev/null

  ok "Frontend prepared."
}

# start frontend in background (Vite)
start_frontend() {
  if ! command -v npm >/dev/null 2>&1; then
    warn "npm not available. Skipping starting frontend."
    return
  fi

  ensure_dir "$(dirname "$FRONTEND_LOG")"
  ensure_dir "$(dirname "$FRONTEND_PID")"

  pushd "$FRONTEND_DIR" >/dev/null

  if [ -f "$FRONTEND_PID" ]; then
    PID=$(cat "$FRONTEND_PID" 2>/dev/null || echo "")
    if [ -n "$PID" ] && kill -0 "$PID" 2>/dev/null; then
      warn "Frontend already running (PID $PID). Use './scripts/run-dev.sh stop' to stop."
      popd >/dev/null
      return
    else
      rm -f "$FRONTEND_PID"
    fi
  fi

  # run vite dev server
  nohup npm run dev > "$FRONTEND_LOG" 2>&1 &

  echo $! > "$FRONTEND_PID"
  ok "Frontend started (PID $(cat "$FRONTEND_PID")). Logs: $FRONTEND_LOG"

  popd >/dev/null
}

stop_backend() {
  if [ -f "$BACKEND_PID" ]; then
    PID=$(cat "$BACKEND_PID")
    if kill -0 "$PID" 2>/dev/null; then
      info "Stopping backend (PID $PID)..."
      kill "$PID" && rm -f "$BACKEND_PID"
      ok "Backend stopped."
      return
    fi
  fi
  warn "Backend not running (no PID)."
}

stop_frontend() {
  if [ -f "$FRONTEND_PID" ]; then
    PID=$(cat "$FRONTEND_PID")
    if kill -0 "$PID" 2>/dev/null; then
      info "Stopping frontend (PID $PID)..."
      kill "$PID" && rm -f "$FRONTEND_PID"
      ok "Frontend stopped."
      return
    fi
  fi
  warn "Frontend not running (no PID)."
}

show_status() {
  echo "=== Status ==="
  if [ -f "$BACKEND_PID" ]; then
    PID=$(cat "$BACKEND_PID")
    if kill -0 "$PID" 2>/dev/null; then
      echo "Backend: running (PID $PID) - http://$UVICORN_HOST:$UVICORN_PORT"
    else
      echo "Backend: PID file exists but process not running."
    fi
  else
    echo "Backend: stopped"
  fi

  if [ -f "$FRONTEND_PID" ]; then
    PID=$(cat "$FRONTEND_PID")
    if kill -0 "$PID" 2>/dev/null; then
      echo "Frontend: running (PID $PID) - http://127.0.0.1:$VITE_PORT"
    else
      echo "Frontend: PID file exists but process not running."
    fi
  else
    echo "Frontend: stopped"
  fi

  echo
  echo "Backend log: $BACKEND_LOG"
  echo "Frontend log: $FRONTEND_LOG"
}

tail_logs() {
  T="$1"
  case "$T" in
    backend) tail -n 200 -f "$BACKEND_LOG" ;;
    frontend) tail -n 200 -f "$FRONTEND_LOG" ;;
    all) tail -n 200 -f "$BACKEND_LOG" "$FRONTEND_LOG" ;;
    *) tail -n 200 -f "$BACKEND_LOG" ;;
  esac
}

# run with docker compose dev
run_docker_compose() {
  info "Running docker-compose.dev.yml (from $BACKEND_DIR)"
  pushd "$BACKEND_DIR" >/dev/null
  if ! command -v docker >/dev/null 2>&1; then
    err "docker not found"
    popd >/dev/null
    return 1
  fi
  docker compose -f docker-compose.dev.yml up --build
  popd >/dev/null
}

# CLI
cmd="${1:-start}"

case "$cmd" in
  start)
    check_environment
    prepare_backend
    start_backend
    prepare_frontend
    start_frontend
    show_status
    ;;

  stop)
    stop_frontend
    stop_backend
    ;;

  status)
    show_status
    ;;

  logs)
    tail_logs "${2:-backend}"
    ;;

  docker)
    run_docker_compose
    ;;

  restart)
    $0 stop
    sleep 1
    $0 start
    ;;

  *)
    echo "Usage: $0 {start|stop|status|logs [backend|frontend|all]|docker|restart}"
    exit 2
    ;;
esac
