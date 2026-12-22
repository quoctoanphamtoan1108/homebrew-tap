#!/bin/bash
set -euo pipefail
# shellcheck source=ci/verify.sh
source "$(dirname "${BASH_SOURCE[0]}")/verify.sh"
# shellcheck source=ci/daemon.sh
source "$(dirname "${BASH_SOURCE[0]}")/daemon.sh"

tap=quoctoanphamtoan1108/tap
name=$tap/macside
cask=Casks/macside.rb
active=
work=
pid=
owns_tap=0
owns_app=0
summary=${GITHUB_STEP_SUMMARY:-/dev/null}

report() {
  printf '[tap] result=%s test="%s" detail="%s"\n' "$1" "$2" "${3:-}"
  printf '| %s | %s | %s |\n' "$1" "$2" "${3:-}" >> "$summary"
}

# Invoke each phase as a simple command. Bash suppresses errexit in if/|| tests.
phase() {
  active=$1
  shift
  "$@"
  report PASS "$active"
  active=
}

finish() {
  local rc=$? failed=0
  trap - EXIT INT TERM
  set +e
  if [[ $rc != 0 ]]; then report FAIL "${active:-setup}" "exit $rc"; fi
  if [[ $owns_app = 1 ]]; then
    cleanup_demo || failed=1
    brew uninstall --cask "$name" || failed=1
  fi
  if [[ $owns_tap = 1 ]]; then brew untap "$tap" || failed=1; fi
  if [[ -n "$work" ]]; then rm -rf -- "$work" || failed=1; fi
  if [[ $failed = 1 ]]; then
    report FAIL cleanup
    if [[ $rc = 0 ]]; then rc=1; fi
  else
    report PASS cleanup
  fi
  exit "$rc"
}

setup() {
  [[ "${GITHUB_ACTIONS:-}" = true && "${HOST_KIND:-}" = github-hosted && "$(uname)" = Darwin ]]
  work=$(mktemp -d /tmp/macside-ci.XXXXXXXX)
  work=$(cd "$work" && pwd -P)
  export MACSIDE_HOME="$work/config" HOME="$work/home"
  export HOMEBREW_CACHE="$work/cache" HOMEBREW_CASK_OPTS="--appdir=$work/Apps"
  export HOMEBREW_NO_AUTO_UPDATE=1 HOMEBREW_NO_ANALYTICS=1
  mkdir -m 700 "$MACSIDE_HOME" "$HOME" "$work/Apps"
  app="$work/Apps/MacSide.app"
  bin="$app/Contents/MacOS"
  cli="$(brew --prefix)/bin/macside"
  repo=$(brew --repo "$tap")
  [[ ! -e "$cli" && ! -L "$cli" && ! -e "$repo" && ! -L "$repo" ]]
  [[ ! -e "$(brew --caskroom)/macside" ]]
  brew tap "$tap" "file://$PWD"
  owns_tap=1
  brew trust --cask "$name"
  head=$(git rev-parse HEAD)
  git -C "$repo" checkout --detach "$head"
  cmp "$cask" "$repo/$cask"
}

plan() {
  previous=
  current=$(cask_version "$cask")
  mode=$(signing_mode "$cask")
  if [[ -n "${BASE_SHA:-}" && ! "$BASE_SHA" =~ ^0+$ ]]; then
    [[ "$BASE_SHA" =~ ^[a-f0-9]{40}$ ]]
    git cat-file -e "$BASE_SHA^{commit}"
    if git cat-file -e "$BASE_SHA:$cask" 2>/dev/null; then
      git show "$BASE_SHA:$cask" > "$work/previous.rb"
      previous=$(cask_version "$work/previous.rb")
      previous_mode=$(signing_mode "$work/previous.rb")
      if [[ "$previous_mode" = developer-id && "$mode" != developer-id ]]; then
        echo 'Refusing signing downgrade' >&2
        return 1
      fi
    fi
  fi
  decision=$(upgrade_plan "$previous" "$current")
}

install_cask() {
  owns_app=1
  brew install --cask "$name"
}

save_config() {
  printf '\n# preserved user setting\n' >> "$MACSIDE_HOME/config.toml"
  cp "$MACSIDE_HOME/config.toml" "$work/saved.toml"
}

check_config() {
  cmp "$work/saved.toml" "$MACSIDE_HOME/config.toml"
}

uninstall_cask() {
  brew uninstall --cask "$name"
  owns_app=0
  [[ ! -e "$app" && ! -L "$cli" && ! -e "$cli" ]]
  check_config
}

exercise() {
  phase "$1 bundle and CLI" verify_bundle "$2" "$3"
  phase "$1 daemon readiness" start_demo
  phase "$1 health" health_check
  phase "$1 shutdown" stop_demo
}

lifecycle() {
  if [[ "$decision" = upgrade ]]; then
    phase 'select previous release' git -C "$repo" checkout --detach "$BASE_SHA"
    phase 'previous download and audit' verify_download "$repo/$cask" "$previous"
    phase 'previous install' install_cask
    exercise previous "$previous" "$previous_mode"
    phase 'save configuration' save_config
    phase 'select new release' git -C "$repo" checkout --detach "$head"
  else
    report SKIP upgrade "$decision"
  fi
  phase 'style, strict audit and download SHA-256' verify_download "$repo/$cask" "$current"
  if [[ "$decision" = upgrade ]]; then
    phase upgrade brew upgrade --cask "$name"
    phase 'configuration after upgrade' check_config
    exercise upgraded "$current" "$mode"
    phase 'upgraded uninstall and configuration' uninstall_cask
    phase 'reset isolated config for fresh install' rm "$MACSIDE_HOME/config.toml"
  fi
  phase 'fresh install' install_cask
  exercise fresh "$current" "$mode"
  phase 'save fresh config' save_config
  phase 'uninstall and configuration' uninstall_cask
}

main() {
  trap finish EXIT
  trap 'exit 130' INT
  trap 'exit 143' TERM
  printf '### MacSide Tap\n\n| Result | Test | Detail |\n|---|---|---|\n' >> "$summary"
  phase 'required files' require_files
  phase 'isolated Homebrew tap' setup
  phase 'release metadata and versions' plan
  lifecycle
}

if [[ "${BASH_SOURCE[0]}" = "$0" ]]; then main; fi
