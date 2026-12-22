#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
root=$PWD
source ci/run.sh

sandbox=$(mktemp -d /tmp/macside-test.XXXXXXXX)
trap 'rm -rf -- "$sandbox"' EXIT
summary="$sandbox/summary"
export GITHUB_STEP_SUMMARY="$summary"
cd "$sandbox"
mkdir Casks
printf 'fixture\n' > LICENSE
cp LICENSE README.md
reject() {
  if "$@" > /dev/null 2>&1; then
    printf 'Unexpected success: %s\n' "$*" >&2
    exit 1
  fi
}

reject require_files
: > "$cask"
reject require_files
printf '%s\n' '# macside-release: {"signing":"adhoc"}' '  version "2.10.1"' > "$cask"
require_files
[[ "$(signing_mode "$cask")" = adhoc ]]
[[ "$(cask_version "$cask")" = 2.10.1 ]]
reject signing_mode LICENSE
printf '# macside-release: {"signing":"other"}\n' > bad
reject signing_mode bad
cat "$cask" "$cask" > duplicate
reject signing_mode duplicate
printf '# macside-release: {"signing":"developer-id"}\n' > production
[[ "$(signing_mode production)" = developer-id ]]

# Check both slices and ensure a failure in one slice cannot fall back.
cat > codesign <<'STUB'
#!/bin/bash
set -euo pipefail
if [[ $1 = --verify ]]; then exit 0; fi
if [[ $3 = arm64 && ${BAD_ARM:-} = 1 ]]; then echo Signature=adhoc; exit 0; fi
echo TeamIdentifier=AB12345678
echo 'Authority=Developer ID Application: Test'
STUB
chmod +x codesign
(
  export PATH="$sandbox:$PATH" MACSIDE_TEAM_ID=AB12345678
  verify_signature fixture developer-id
  reject bash -c "source \"\$1\"; verify_signature fixture adhoc" _ "$root/ci/verify.sh"
  export BAD_ARM=1
  reject bash -c "source \"\$1\"; verify_signature fixture developer-id" _ "$root/ci/verify.sh"
  unset BAD_ARM
  export MACSIDE_TEAM_ID=ZZ12345678
  reject bash -c "source \"\$1\"; verify_signature fixture developer-id" _ "$root/ci/verify.sh"
)
[[ "$(upgrade_plan '' 2.0.0)" = 'first Cask' ]]
[[ "$(upgrade_plan 2.0.0 2.0.0)" = 'unchanged version' ]]
[[ "$(upgrade_plan 2.9.0 2.10.0)" = upgrade ]]
reject upgrade_plan 2.0.0 1.0.0
digest=$(shasum -a 256 LICENSE)
check_digest LICENSE "${digest%% *}"
reject check_digest LICENSE missing
reject check_digest "$cask" "${digest%% *}"

# Execute a real failing entry point, including its exit trap.
mv LICENSE missing
rc=0
GITHUB_STEP_SUMMARY="$summary" bash "$root/ci/run.sh" >/dev/null 2>&1 || rc=$?
[[ $rc = 1 ]]
grep -q 'FAIL | required files' "$summary"
rc=0
bash -c 'source "$1/ci/run.sh"; brew() { return 42; }; owns_tap=1; trap finish EXIT; phase deliberate bash -c "exit 37"' _ "$root" \
  > "$sandbox/failure" || rc=$?
[[ $rc = 37 ]]
grep -q 'result=FAIL test="deliberate"' "$sandbox/failure"
grep -q 'result=FAIL test="cleanup"' "$sandbox/failure"

# Exercise control flow without invoking brew or touching an installed package.
(
  repo=$sandbox
  current=2.10.1
  mode=adhoc
  decision='unchanged version'
  phase() { report PASS "$1"; }
  lifecycle > "$sandbox/skipped"
  grep -q 'result=SKIP.*unchanged version' "$sandbox/skipped"
  grep -q 'result=PASS.*fresh install' "$sandbox/skipped"
  decision=upgrade
  previous=2.9.0
  previous_mode=adhoc
  BASE_SHA=base
  head='pr'
  MACSIDE_HOME=$sandbox
  lifecycle > "$sandbox/upgraded"
  grep -q 'result=PASS test="upgrade"' "$sandbox/upgraded"
  grep -q 'result=PASS.*fresh install' "$sandbox/upgraded"
)
echo 'Tap script contract checks passed'
