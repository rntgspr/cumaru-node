#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
export PATH="$tmp:$PATH" CALLS="$tmp/calls"

cat > "$tmp/gh" <<'MOCK'
#!/usr/bin/env bash
set -eu
printf 'gh %s\n' "$*" >> "$CALLS"
case "$*" in
  'release view -R rntgspr/cumaru --json tagName --jq .tagName') echo 0.15.6 ;;
  'release view 0.15.6 -R rntgspr/cumaru') exit "$UPSTREAM_STATUS" ;;
  'release view 0.15.6') exit "$MIRROR_STATUS" ;;
  'release create 0.15.6 --target main --title Cumaru 0.15.6 --notes Wraps https://github.com/rntgspr/cumaru/releases/tag/0.15.6') ;;
  'workflow run publish.yml --ref main -f version=0.15.6') ;;
  *) exit 99 ;;
esac
MOCK
cat > "$tmp/npm" <<'MOCK'
#!/usr/bin/env bash
set -eu
printf 'npm %s\n' "$*" >> "$CALLS"
[[ "$*" == 'view @cumaru/cumaru dist-tags.latest --json --registry=https://registry.npmjs.org' ]]
[[ "$REGISTRY_STATUS" == 0 ]] || exit "$REGISTRY_STATUS"
printf '%s\n' "$REGISTRY_LATEST"
MOCK
chmod +x "$tmp"/{gh,npm}

run() {
  : > "$CALLS"
  export GITHUB_EVENT_NAME="$1" REQUESTED_VERSION="$2" REGISTRY_LATEST="$3"
  export MIRROR_STATUS="$4" REGISTRY_STATUS="$5" UPSTREAM_STATUS="$6"
  local status=0
  bash scripts/sync-upstream-release.sh > "$tmp/out" 2>&1 || status=$?
  if [[ "$7" == ok ]]; then
    [[ "$status" == 0 ]] || { cat "$tmp/out"; return 1; }
  else
    [[ "$status" != 0 ]] || { cat "$tmp/out"; return 1; }
  fi
}
dispatched() { grep -Fxq 'gh workflow run publish.yml --ref main -f version=0.15.6' "$CALLS"; }
created() { grep -q '^gh release create ' "$CALLS"; }
no_writes() { if grep -Eq '^gh (release create|workflow run) ' "$CALLS"; then cat "$CALLS"; return 1; fi; }

run schedule '' '"0.15.1-rev2"' 1 0 0 ok
grep -Fxq 'gh release view -R rntgspr/cumaru --json tagName --jq .tagName' "$CALLS"
created
dispatched

run workflow_dispatch 0.15.6 '"0.15.1-rev2"' 0 0 0 ok
dispatched
if created; then exit 1; fi

run repository_dispatch 0.15.6 '"0.15.1"' 1 0 0 ok
created
dispatched

for latest in '"0.15.6"' '"0.15.6-rev2"' '"0.15.10"' '"0.16.0"'; do
  run schedule '' "$latest" 0 0 0 ok
  no_writes
done

run repository_dispatch '' '"0.15.1"' 1 0 0 fail
no_writes
run workflow_dispatch 'not-semver' '"0.15.1"' 1 0 0 fail
no_writes
run workflow_dispatch 0.15.6 '"0.15.1"' 1 0 1 fail
no_writes
run schedule '' '' 1 1 0 fail
no_writes
run schedule '' '"unexpected"' 1 0 0 fail
no_writes
echo 'Sync release scenarios passed'
