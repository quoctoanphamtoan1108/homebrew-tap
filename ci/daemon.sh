#!/bin/bash
set -euo pipefail

# macOS has no guaranteed GNU timeout. Bound each CLI request independently.
bounded() {
  python3 -c 'import subprocess, sys
try:
    sys.exit(subprocess.run(sys.argv[1:], timeout=10).returncode)
except subprocess.TimeoutExpired:
    sys.exit(124)' "$@"
}

daemon_running() {
  local cmd
  [[ "${pid:-}" =~ ^[1-9][0-9]+$ ]] || return 1
  cmd=$(ps -ww -p "$pid" -o command=) || return 1
  [[ "$cmd" = "${bin:?}/macside-daemon --demo" ]]
}

wait_for_exit() {
  local n
  for ((n=0; n<50; n++)); do
    if ! daemon_running && [[ ! -S "$MACSIDE_HOME/agent.sock" ]]; then
      return 0
    fi
    sleep 0.1
  done
  return 1
}

start_demo() {
  local response
  [[ ! -e "$MACSIDE_HOME/agent.sock" ]]
  # daemon start polls IPC readiness before returning the connected status.
  response=$(bounded "${cli:?}" --json daemon start --demo)
  pid=$(jq -er 'select(.demo == true) | .pid | select(type == "number" and . > 1)' <<<"$response")
  daemon_running
  [[ -S "$MACSIDE_HOME/agent.sock" ]]
}

health_check() {
  bounded "$cli" --json status |
    jq -e --argjson pid "$pid" '.demo == true and .pid == $pid and (.desktop.windows | length > 0)' >/dev/null
  bounded "$cli" config validate
}

stop_demo() {
  bounded "$cli" daemon stop
  wait_for_exit
  pid=
}

cleanup_demo() {
  # Only contact the socket under this run's private MACSIDE_HOME.
  if [[ -S "$MACSIDE_HOME/agent.sock" && -x "$cli" ]]; then
    bounded "$cli" daemon stop >/dev/null 2>&1 || true
  fi
  if ! wait_for_exit; then
    if daemon_running; then
      kill -TERM "$pid" || true
      sleep 1
      if daemon_running; then kill -KILL "$pid" || true; fi
    fi
    if daemon_running; then return 1; fi
  fi
}
