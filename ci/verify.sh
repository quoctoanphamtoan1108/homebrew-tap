#!/bin/bash
set -euo pipefail

require_files() {
  local file
  for file in LICENSE README.md Casks/macside.rb; do
    if [[ ! -f "$file" || ! -s "$file" || -L "$file" ]]; then
      printf 'Missing, empty or linked file: %s\n' "$file" >&2
      return 1
    fi
  done
}

# Read the generator's data without sourcing Ruby or interpreting prose.
signing_mode() {
  sed -n 's/^# macside-release: //p' "$1" |
    jq -esr 'if length == 1 and (.[0] == {"signing":"adhoc"} or .[0] == {"signing":"developer-id"})
             then .[0].signing else error("Missing or invalid signing declaration") end'
}

cask_version() {
  local value
  value=$(sed -n 's/^  version "\([^"]*\)"$/\1/p' "$1") || return 1
  [[ "$value" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || return 1
  printf '%s\n' "$value"
}

upgrade_plan() {
  local previous=$1 current=$2
  if [[ -z "$previous" ]]; then
    echo 'first Cask'
  elif [[ "$previous" = "$current" ]]; then
    echo 'unchanged version'
  elif jq -en --arg old "$previous" --arg new "$current" \
    'def parts: split(".") | map(tonumber); ($new|parts) > ($old|parts)' >/dev/null; then
    echo upgrade
  else
    echo 'Version moved backwards' >&2
    return 1
  fi
}

check_digest() {
  local actual
  [[ "$2" =~ ^[a-f0-9]{64}$ && -s "$1" ]] || return 1
  actual=$(shasum -a 256 "$1") || return 1
  [[ "${actual%% *}" = "$2" ]]
}

verify_download() {
  local file=$1 version=$2 expected
  brew style "$file"
  brew audit --strict --cask "${name:?}"
  expected=$(sed -n 's/^  sha256 "\([^"]*\)"$/\1/p' "$file")
  brew info --cask --json=v2 "$name" |
    jq -e --arg v "$version" --arg sha "$expected" \
      '.casks | length == 1 and .[0].version == $v and .[0].sha256 == $sha' >/dev/null
  brew fetch --cask "$name"
  image=$(brew --cache --cask "$name")
  check_digest "$image" "$expected"
}

verify_signature() {
  local path=$1 mode=$2 arch info
  codesign --verify --strict --all-architectures "$path"
  for arch in arm64 x86_64; do
    info=$(codesign -dv --arch "$arch" --verbose=4 "$path" 2>&1)
    case "$mode" in
      adhoc) grep -Fxq 'Signature=adhoc' <<<"$info" ;;
      developer-id)
        [[ "${MACSIDE_TEAM_ID:-}" =~ ^[A-Z0-9]{10}$ ]]
        grep -Fxq "TeamIdentifier=$MACSIDE_TEAM_ID" <<<"$info"
        grep -q '^Authority=Developer ID Application:' <<<"$info"
        ;;
      *) return 1 ;;
    esac
  done
}

verify_bundle() {
  local version=$1 mode=$2 exe info arch
  codesign --verify --deep --strict "${app:?}"
  for exe in macside macside-daemon macside-gui; do
    for arch in arm64 x86_64; do
      lipo "${bin:?}/$exe" -verify_arch "$arch"
    done
    verify_signature "$bin/$exe" "$mode"
  done
  if [[ "$mode" = developer-id ]]; then
    codesign --verify --strict "$image"
    info=$(codesign -dv --verbose=4 "$image" 2>&1)
    grep -Fxq "TeamIdentifier=$MACSIDE_TEAM_ID" <<<"$info"
    grep -q '^Authority=Developer ID Application:' <<<"$info"
    xcrun stapler validate "$image"
    spctl --assess --type open --context context:primary-signature "$image"
    spctl --assess --type execute "$app"
  fi
  [[ "$(/usr/libexec/PlistBuddy -c 'Print :CFBundleIdentifier' "$app/Contents/Info.plist")" = app.macside.manager ]]
  [[ "$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$app/Contents/Info.plist")" = "$version" ]]
  [[ -L "${cli:?}" && "$cli" -ef "$bin/macside" ]]
  [[ "$(bounded "$cli" --version)" = "macside $version" ]]
  [[ "$(bounded "$bin/macside-daemon" --install-channel)" = '"homebrew"' ]]
  bounded "$cli" --help >/dev/null
  local rc=0
  bounded "$cli" invalid-command >/dev/null 2>&1 || rc=$?
  [[ $rc = 2 ]]
}
