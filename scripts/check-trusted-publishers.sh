#!/usr/bin/env bash
set -euo pipefail

# Fails before any upload when npm cannot exchange this workflow's OIDC identity
# for a publish token for one of the assembled packages. Never prints a token.
cd "$(dirname "$0")/.."

: "${ACTIONS_ID_TOKEN_REQUEST_URL:?missing; the job needs permissions: id-token: write}"
: "${ACTIONS_ID_TOKEN_REQUEST_TOKEN:?missing; the job needs permissions: id-token: write}"
registry="${NPM_REGISTRY:-https://registry.npmjs.org}"

id_token="$(curl -fsS -H "Authorization: bearer $ACTIONS_ID_TOKEN_REQUEST_TOKEN" \
  "$ACTIONS_ID_TOKEN_REQUEST_URL&audience=npm:registry.npmjs.org" | node -pe 'JSON.parse(require("fs").readFileSync(0,"utf8")).value')"
echo "::add-mask::$id_token"

failed=0
for manifest in "${PACKAGES_DIR:-npm}"/*/package.json; do
  name="$(node -p 'require(require("path").resolve(process.argv[1])).name' "$manifest")"
  body="$(mktemp)"
  code="$(curl -sS -o "$body" -w '%{http_code}' -X POST \
    -H "Authorization: Bearer $id_token" \
    "$registry/-/npm/v1/oidc/token/exchange/package/${name/\//%2f}" || true)"
  if [[ "$code" == 200 ]]; then
    echo "ok: $name accepts this workflow"
  else
    # Only the server's error message is shown; a 200 body (a token) is never read.
    message="$(node -pe 'try { JSON.parse(require("fs").readFileSync(process.argv[1],"utf8")).message || "" } catch { "" }' "$body")"
    echo "::error::Trusted publishing check failed for $name (HTTP $code): ${message:-no message}. In npm settings for $name, add a GitHub Actions trusted publisher for ${GITHUB_REPOSITORY:-owner/repo}, workflow publish.yml, with the same environment as the job."
    failed=1
  fi
  rm -f "$body"
done

exit "$failed"
