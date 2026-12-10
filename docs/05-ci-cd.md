# 5. CI/CD

This chapter explains how code travels from a change to a release, and which automated checks it must pass on the way. It describes the repository and its pipelines, the measures that keep the pipelines themselves trustworthy, the path a change follows, the settings the owner should apply on GitHub, and what it all costs. Read it to understand what "CI passed" guarantees, and what it does not.

## 5.1 Pieces

The delivery process is made of a handful of parts, each with one job. Together they make sure that every change is built, tested and checked the same way, whoever wrote it.

| Piece | What it is |
|---|---|
| Repository | [`lefkona/Navspaces`](https://github.com/lefkona/Navspaces), public. `main` holds released code; `dev` collects merged pull requests. |
| `CLAUDE.md` | Rules for AI coding assistants working on the code (priorities, forbidden APIs, how to build). Changes arrive as pull requests; CI is the judge of whether they build. |
| `ci.yml` | Every push and PR, on GitHub's `macos-26` runner: source guard rails → unit tests → build app → binary security checks → 5-second launch smoke test (also checks for open sockets) → checksum → upload `Navspaces.zip` as a build artifact (kept 14 days). |
| `codeql.yml` | CodeQL static analysis of the Swift code (security-and-quality queries) on pushes to `main`, PRs and weekly. Fails on error-level findings. Results are kept as a SARIF artifact for 30 days. |
| `release.yml` | Push a tag `vX.Y.Z`, or Actions › Release › Run workflow with a version → same checks → GitHub Release with `Navspaces.zip` and its SHA-256. Build provenance attestation runs automatically because the repo is public. |
| `dependabot.yml` | Weekly PRs when a pinned GitHub Action has a new version. The app itself has no dependencies. |

## 5.2 Pipeline hardening

A pipeline that builds the app could also be used to tamper with it, so the pipeline needs protecting too. The measures below limit what any single step, or any outside action, can do.

- Every action is pinned to a full commit SHA, with its version in a comment: `actions/checkout` v7.0.1, `actions/upload-artifact` v7.0.2, `github/codeql-action` v4.39.5 and `actions/attest-build-provenance` v4.2.2.
- The default permission is `permissions: contents: read`. Only the release job gets write permissions: `contents: write` to create the release, and `id-token: write` and `attestations: write` for the build provenance.
- Checkout uses `persist-credentials: false`, so later steps can't reuse the token.
- There are no secrets, no self-hosted runners and no `pull_request_target`.
- The tag is validated (`vX.Y.Z`) before it is used anywhere.

## 5.3 Flow

The pieces above come together in one path from a feature branch to your Mac. A change is checked at every hop, and a release runs the same checks again before anything is published:

```
feature branch ──push──▶ CI (build, test, security, smoke) ──▶ PR into dev (CI + CodeQL) ──▶ merge
dev ──PR──▶ main (CI + CodeQL) ──▶ merge
main ──tag v0.1.0──▶ Release (same checks) ──▶ GitHub Release: Navspaces.zip + SHA-256
                                               │
your Mac ◀── download, verify SHA-256 ─────────┘   (or build from source yourself: strongest)
```

## 5.4 Recommended repository settings (set by the owner on GitHub)

Some protections can't be written into the workflows and must be switched on in GitHub's settings. The owner should apply these three:

1. Settings › Branches › Add rule for `main`: require a pull request, and require the status checks "Build, test, security checks (macOS 26)" and "analyze".
2. Settings › Actions › General: choose "Allow lefkona actions and select non-lefkona actions" and allow `actions/*` and `github/codeql-action/*` only. Set Workflow permissions to "Read repository contents".
3. Settings › Code security: turn on Dependabot alerts and secret scanning if they are offered.

## 5.5 Costs

Running all these checks costs nothing, because GitHub-hosted runners, macOS included, are free for public repositories. One CI run takes roughly 4–6 minutes, and CodeQL roughly 8–10 minutes. To keep things quick, CodeQL runs only on `main`, on PRs and weekly, not on every branch push.
