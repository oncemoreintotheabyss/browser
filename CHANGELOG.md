# Changelog

Repo-wide changes only: scripts, CI, templates, tooling.
Each package keeps its own `CHANGELOG.md`.

Newest first: add new entries at the top of their section.

## Unreleased

- SwiftLint's `closure_parameter_position` is off (it contradicts `swift format`); `AGENT.md` explains rebasing after a squash merge; RuboCop skips agent worktrees under `.claude/`.
- Plan: more optional feature ideas (native media players, ZIM export, an outbox, one feed for everything, a local-first agent panel, desktop widgets, Sherlock-style channels).
- Plan and docs: the renderer and the JavaScript engine are swappable on their own (JavaScriptCore behind our renderer, WebKit behind the app); the JavaScript engine is standalone with an embedding API that grows, then freezes; iOS is built assuming third-party engines will be allowed, and nothing rules out a JIT.
- `docs/`: a system map, a page per area (app, HTML, CSS, layout and paint, text, JavaScript, networking), and a journal of how the project was built.
- The conformance result template has a "Networking" area; every package's copy is recopied.
- CI uploads each package job's conformance results, and a failed job's reference image failures, as artifacts, and runs the repo's RSpec specs. A weekly (and manually triggered) Conformance workflow tests every opted-in package and opens or updates one pull request refreshing `project/CONFORMANCE.md`.
- Conformance results: packages copy `Templates/Conformance/ConformanceResult.swift` into their tests to write each ratchet's counts as JSON to `.build/conformance/`, and `script/conformance` runs, collects, and prints them, and writes `project/CONFORMANCE.md` and `project/conformance.json`. The repo's Ruby has RSpec specs in `spec/`. A change under `project/` no longer tests every package.
- SwiftLint's line length ignores lines whose length comes from a URL, so spec citations stay on one line.
- CI's macOS jobs time out after 20 minutes; SwiftLint allows identifiers up to 70 characters and no longer flags `String(decoding:as:)`; `AGENT.md` spells out where fixtures and expected-failure lists live and when an inline lint disable is acceptable.
- SwiftLint: `opening_brace` is off (it contradicts `swift format`) and `case` statements no longer count toward cyclomatic complexity.
- CI builds and tests packages and apps once, in the merge queue, instead of on the pull request, in the queue, and again on `main`. Working out what a change affects moved to a Linux runner.
- CI lints and builds an app (macOS and iOS simulator) when it or a package it references changes; a change under `Apps/` no longer tests every package.
- Plan: a "Measuring progress" section listing the test suites and how each is used.
- `script/fetch-suite` fetches a conformance suite at a pinned commit into a cache shared across worktrees; each package's `script/bootstrap` calls it, and CI runs that before the tests.
- The project plan now lives in the repo at `project/PLAN.md`.
- Markdown linting with `mdl`, in `script/lint-repo` (run by `script/lint`) and CI.
- Changelog entries are ordered newest first.
- Renamed `script/new-package` to `script/generate`.
- `STYLE.md`, the code style guide, starting with how initialisms are capitalized.
- Gemfile with RuboCop to lint the Brewfile, Gemfile, and Ruby scripts; runs in `script/lint` and CI.
- CI that tests only the packages a change affects, plus their dependents.
- `script/generate` and the package template it generates from.
- Repo-wide scripts that run the matching script in every package.
- Repo scaffold: README, AGENT.md, license, changelog.
