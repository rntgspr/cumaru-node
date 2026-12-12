#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
export PATH="$tmp:$PATH" CALLS="$tmp/calls"
export ACTIONS_ID_TOKEN_REQUEST_URL="https://token.invalid/?x=1" ACTIONS_ID_TOKEN_REQUEST_TOKEN=request-secret
export GITHUB_REPOSITORY=owner/repo PACKAGES_DIR="$tmp/npm"
for p in cumaru cli-darwin-arm64 cli-linux-x64; do
  mkdir -p "$tmp/npm/$p"
  n="@cumaru/$p"; [[ $p == cumaru ]] && n="@cumaru/cumaru"
  printf "{\"name\":\"%s\"}" "$n" > "$tmp/npm/$p/package.json"
done

# Fake curl: the id-token call returns a JWT stand-in; the exchange call returns
# 404 for the package named in FAIL_PACKAGE and 200 with a secret body otherwise.
cat > "$tmp/curl" <<'MOCK'
#!/usr/bin/env bash
set -eu
out="" ; url=""
while [[ $# -gt 0 ]]; do
  case "$1" in
    -o) out="$2"; shift ;;
    -w|-H|-X) shift ;;
    http*) url="$1" ;;
  esac
  shift
done
printf '%s\n' "$url" >> "$CALLS"
if [[ "$url" == *audience=* ]]; then echo '{"value":"id-token-secret"}'; exit 0; fi
if [[ "$url" == *"$FAIL_PACKAGE"* ]]; then
  echo '{"message":"OIDC token exchange error - package not found"}' > "$out"; printf 404
else
  echo '{"token":"npm-token-secret"}' > "$out"; printf 201
fi
MOCK
chmod +x "$tmp/curl"

# Scenario 1: every package accepts the workflow.
FAIL_PACKAGE=none bash scripts/check-trusted-publishers.sh > "$tmp/ok.out"
grep -q 'ok: @cumaru/cumaru accepts' "$tmp/ok.out"
! grep -q 'npm-token-secret' "$tmp/ok.out"

# Scenario 2: one package fails; names it, exits non-zero, leaks nothing.
: > "$CALLS"
if FAIL_PACKAGE=cli-darwin-arm64 bash scripts/check-trusted-publishers.sh > "$tmp/fail.out" 2>&1; then
  echo "expected failure"; exit 1
fi
grep -q 'failed for @cumaru/cli-darwin-arm64 (HTTP 404)' "$tmp/fail.out"
grep -q 'ok: @cumaru/cli-linux-x64' "$tmp/fail.out"
! grep -qE 'npm-token-secret|id-token-secret|request-secret' "$tmp/fail.out"
grep -q '@cumaru%2fcli-darwin-arm64' "$CALLS"

echo "Trusted publisher check scenarios passed"
