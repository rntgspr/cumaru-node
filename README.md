# @cumaru/cumaru

[![Star](https://img.shields.io/github/stars/rntgspr/cumaru-node?label=star&logo=github)](https://github.com/rntgspr/cumaru-node)
[![Release](https://img.shields.io/github/v/release/rntgspr/cumaru-node?label=release)](https://github.com/rntgspr/cumaru-node/releases/latest)
[![License](https://img.shields.io/npm/l/@cumaru/cumaru)](https://www.npmjs.com/package/@cumaru/cumaru)
[![Tests](https://img.shields.io/github/actions/workflow/status/rntgspr/cumaru-node/ci.yml?branch=main&label=tests&logo=githubactions&logoColor=white)](https://github.com/rntgspr/cumaru-node/actions/workflows/ci.yml)
[![npm](https://img.shields.io/npm/v/@cumaru/cumaru?logo=npm)](https://www.npmjs.com/package/@cumaru/cumaru)
[![Sponsor](https://img.shields.io/badge/sponsor-rntgspr-ea4aaa?logo=githubsponsors&logoColor=white)](https://github.com/sponsors/rntgspr)

The [Cumaru](https://cumaru.dev) CLI, distributed through npm.

**Give your AI agents roots.** Cumaru is a context-oriented framework for AI-assisted work. It
turns your repository into a navigable knowledge tree for AI coding agents such as Claude Code,
Codex, and OpenCode: a durable knowledge base, spec-driven development plans, and execution
disciplines. It is an alternative to OpenSpec, Spec Kit, and memory-bank workflows.

This package is only a thin Node.js wrapper: it runs the official `cumaru` binary for your
platform and adds no behavior of its own.

- Website and docs: [cumaru.dev](https://cumaru.dev)
- CLI source and releases: [rntgspr/cumaru](https://github.com/rntgspr/cumaru)

## Install

Run without installing:

```bash
npx @cumaru/cumaru help
```

Add it to a project:

```bash
npm install --save-dev @cumaru/cumaru
npx cumaru install agent claude
npx cumaru doctor
```

Or install it globally:

```bash
npm install --global @cumaru/cumaru
cumaru version
```

For all commands, run `cumaru help` or see [cumaru.dev](https://cumaru.dev).

## Supported platforms

| OS | Architecture | Package |
|---|---|---|
| macOS | arm64 | `@cumaru/cli-darwin-arm64` |
| macOS | x64 | `@cumaru/cli-darwin-x64` |
| Linux | arm64 | `@cumaru/cli-linux-arm64` |
| Linux | x64 | `@cumaru/cli-linux-x64` |

Windows is not supported, because upstream ships no Windows binary.

## How it works

- `@cumaru/cumaru` contains a small launcher and lists one optional dependency per platform.
- npm installs only the platform package that matches your OS and CPU. Each platform package
  holds only the `cumaru` binary.
- The launcher runs that binary with your arguments, stdio, and exit code.

Do not install with `--omit=optional` or `--no-optional`. The binary ships in an optional package.

To run a different `cumaru` binary through the wrapper, set `CUMARU_BINARY` to its path.

## Versions

The package version follows the upstream Cumaru release:

- `X.Y.Z` wraps the upstream release `X.Y.Z`.
- `X.Y.Z-revN` is a wrapper-only revision (for example docs or launcher fixes) of `X.Y.Z`. It runs
  the same `X.Y.Z` binary and is published under the `latest` tag.

The platform packages `@cumaru/cli-*` only ever carry upstream versions. Every package is
published from this repository through [npm trusted publishing](https://docs.npmjs.com/trusted-publishers)
(OIDC, no npm token) with [npm provenance](https://docs.npmjs.com/generating-provenance-statements).

The package has no install scripts, so it installs under npm v12 defaults without
`npm approve-scripts`.

## Release

**Sync upstream release** accepts the native release notification for a fast path, and
checks the latest native release every four hours without a cross-repository token.
If npm's latest already wraps that version (including a wrapper-only revision) or a
newer one, it skips the run. Otherwise it creates the matching GitHub release if
needed and starts **Publish npm**, even if the wrapper release already existed.

**Publish npm** downloads and verifies the release binaries against SHA256SUMS,
smoke-tests the Linux x64 wrapper, and publishes the four platform packages before
the main package. Existing package versions are skipped on a retry.

### Recover an incomplete publish

1. In npm's Trusted Publisher settings for **each** existing package (the four
   platform packages and the main wrapper), verify GitHub owner **rntgspr**,
   repository **cumaru-node**, workflow **publish.yml**, and no environment while
   the job has no environment. Check that the workflow dispatch trigger is
   allowed if the package settings restrict triggers.
2. When ready to publish, manually run **Sync upstream release** with the numeric
   native tag, or leave it blank to reconcile the latest GitHub release.
3. Confirm the npm latest version and install in a clean directory. If an exact
   package version exists but the latest tag points elsewhere, inspect the tag
   separately; the retry does not overwrite an existing package or retag it.

A green native release does not confirm an npm publish. Check **Publish npm**
separately. A registry 404 during publish is not proof of a specific auth problem.

## License

MIT
