#!/usr/bin/env bash
set -euo pipefail

upstream=rntgspr/cumaru
package=@cumaru/cumaru
version="${REQUESTED_VERSION:-}"

if [[ -z "$version" && "${GITHUB_EVENT_NAME:-}" == repository_dispatch ]]; then
  echo "::error::cumaru-release dispatch is missing a version"
  exit 1
fi
if [[ -z "$version" ]]; then
  version="$(gh release view -R "$upstream" --json tagName --jq .tagName)"
fi
if [[ ! "$version" =~ ^(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)$ ]]; then
  echo "::error::Expected a numeric upstream release tag"
  exit 1
fi
gh release view "$version" -R "$upstream" >/dev/null

# Registry failures or invalid metadata must not trigger a publish. A wrapper-only
# revision (-revN) already carries the binary for the same upstream version.
latest="$(npm view "$package" dist-tags.latest --json --registry=https://registry.npmjs.org)"
decision="$(node -e '
  const candidate = process.argv[1].split(".").map(BigInt);
  const latest = JSON.parse(process.argv[2]);
  const match = typeof latest === "string" &&
    /^(0|[1-9]\d*)\.(0|[1-9]\d*)\.(0|[1-9]\d*)(?:-rev[1-9]\d*)?$/.exec(latest);
  if (!match) throw new Error("Unexpected npm latest tag");
  const current = match.slice(1, 4).map(BigInt);
  const difference = candidate.findIndex((part, i) => part !== current[i]);
  console.log(difference !== -1 && candidate[difference] > current[difference] ? "publish" : "skip");
' "$version" "$latest")"

if [[ "$decision" != publish ]]; then
  echo "npm already carries this upstream version or a newer one"
  exit 0
fi

if ! gh release view "$version" >/dev/null 2>&1; then
  gh release create "$version" --target main --title "Cumaru $version" \
    --notes "Wraps https://github.com/$upstream/releases/tag/$version"
fi

# A release created with GITHUB_TOKEN does not fire the release trigger.
# Dispatch this even when the wrapper release already exists: a previous
# attempt may have failed before the npm wrapper was published.
gh workflow run publish.yml --ref main -f "version=$version"
