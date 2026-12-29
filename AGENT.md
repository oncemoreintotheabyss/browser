# Agent instructions

Rules for anyone working in this repo. Many agents work here at the same time; these rules exist so they do not collide.

The plan is [project/PLAN.md](project/PLAN.md): components, how they depend on each other, and milestones. Read it to see where your task fits.

[docs/](docs/SYSTEM.md) explains the system for people: a map, a page per area, and a journal. When your work changes what an area page says works or does not work, update that page in the same pull request, and for a milestone or a notable decision add a journal post with `script/journal-add "Title"`: each post is its own file under `docs/journal/`, so two pull requests never conflict.

Packages may add their own `AGENT.md` and a `decisions/` folder. Read both before working in that package. Where it conflicts with this file, the package's file wins inside that package.

## Staying out of each other's way

- One task, one package, one branch, one PR.
- Touch only your package's folder. If your task needs a change in another package, that is a separate task and a separate PR.
- Claim a task before starting it: assign yourself the GitHub issue. If there is no issue, create one first.
- Each agent keeps one worktree of its own, at a fixed path, for good: `../worktrees/agent-<n>`, created once with `git worktree add --detach ../worktrees/agent-<n> origin/main`. Its `.build` then stays warm from task to task. Never work in another agent's worktree.
- Start each task in your worktree on a new branch: check that `git status` is clean and `git clean -n` lists nothing, then `git fetch` and `gh issue develop <number> --base main --checkout`. Never name a branch yourself: `gh issue develop` names it after the issue and links the two.
- Once your pull request is pushed and `script/ci-local` is running, start your next task: it tests in a checkout of its own, so you need not wait for the merge. Every branch starts from `main`; never base one on another unmerged branch.

## Issues

An issue is one task: work that one pull request finishes.
Something bigger is not an issue; split it into issues that each fit one pull request.

Every issue carries:

- **One `package:` label,** for the package or app it changes: `package:Style`, `package:Fetch`. Work on shared files (root `script/`, `.github/`, `Templates/`, this file, `project/PLAN.md`) is `package:repo`.
- **One `track:` label,** the package's track in [project/PLAN.md](project/PLAN.md): `track:app`, `track:rendering-engine`, `track:javascript-engine`, `track:networking`, `track:platform`, or `track:tooling`.
- **One milestone,** the one it serves in [project/PLAN.md](project/PLAN.md).
- **An issue type:** Task, Bug, or Feature.

And, only when it applies:

- **Blocked work** links the issue that blocks it with GitHub's "blocked by" relationship, not a label, so the block lifts when that issue closes.
- **`needs:owner`** marks an issue waiting on the owner's approval or decision: an upstream post, a spec call, a choice between products.
- **Sub-issues** are for a split that coordination forces, such as a contract change and then the code that uses it: a parent with two or three sub-issues. They are not for grouping work by package or topic; labels and milestones do that.
- **`maybe`** marks an idea not committed to; **`accessibility`** and **`documentation`** say what the work is about; **`duplicate`** closes a repeat.

## Work still to do lives in issues

Every piece of work that is not done is an open issue. Not a line in a closing comment, not a "Still owed" list in a report, not a note in an `AGENT.md`, a thread, or an agent's memory: those are read once and lost.

- **Before you close an issue,** turn everything left from its scope into successor issues: one issue per pull request's worth of work, labelled and typed as [Issues](#issues) says, with the milestone it serves. An issue may be closed when it is mostly done, as long as what remains has been extracted this way.
- **The closing comment** summarizes what landed and what was decided, and links the successor issues ("Continued in #123, #124"). It does not list remaining work itself.
- **Work you discover along the way** that is outside your scope (a bug in another package, a missing feature something needs) becomes a new issue when you find it, with a sentence on why it matters. Do not fix it in your pull request, and do not leave it only in your report.
- **Your final report** to whoever started you lists the issue numbers you created, not the work itself.
- **Search before you create** (`gh issue list --search "<words>" --state all`), so the same work is not filed twice; add to an existing open issue instead.
- **Design notes, decisions, and known limits** still belong with the package: notes in its `AGENT.md`, decisions and known limits in its `decisions/`. A known limit that someone should fix is also an issue.
- Shared files (root `script/`, `.github/`, `Templates/`, lint and format config, this file) change in their own PRs, never bundled with package work.
- Do not add files that every feature must edit. No central registries, no root manifest listing packages.
- Inside a package, put each spec unit in its own file (one CSS property, one JS builtin, one layout mode). Keep registration tables one entry per line, alphabetized.
- Never commit a `CLAUDE.md`. Agent instructions are always named `AGENT.md`.

## Contracts

- The types that cross a package boundary are a contract. Other agents are building against them right now.
- A contract change is its own PR and updates both sides and the fixtures in the same change.
- Contracts come with hand-written fixtures so downstream packages can be built before upstream ones exist. Build against the fixtures; do not wait.

## How to work

- Small moves. Test first: a small failing test, make it pass, commit.
- While going red and green, run only the tests you are changing, with `swift test --filter <Target>.<Suite>`, so each step takes seconds. `script/test-changed`, run from your package's folder, picks the suites for the files changed on your branch by their names.
- Refactors and behavior changes go in separate commits.
- One logical change per commit. One-line commit messages. Commit small and often.
- Before each commit, `script/lint` and your package's unit tests pass: its `<Name>Tests` target, without the conformance ratchets.
- Before each push, the whole `script/cibuild` passes in your package, conformance ratchets included.
- Add a changelog entry for each meaningful change with `script/changelog-add "Added the thing."`, run from your package's or app's folder (or with `--package Name`, `--app Name`, or `--repo` for a repo-wide change), and commit the file it prints. Never edit a `CHANGELOG.md` by hand: each entry is its own file under `changelog/unreleased/`, so two pull requests never conflict, and `script/changelog-collect` moves them into `CHANGELOG.md`, newest first, in a pull request of its own.
- Small PRs, merged fast. Rebase on `main` often. A long-lived branch is a bug.
- PRs merge automatically when CI is green. CI is the only reviewer, so do not weaken a check to get a PR through.
- Open the PR ready, not draft, then turn on auto-merge: `gh pr merge --auto --squash`. It merges once the `CI` check passes on the pull request.
- `main` only accepts squash merges of pull requests. Do not push to it.
- Pull requests are tested on your Mac, not on CI's macOS runners. After you push, run `script/ci-local`: it builds and tests the packages and apps your change affects, and posts the result to the pull request as the `local-ci` status. Branch rules require that status as well as CI's `CI` check; CI itself only lints the repo and checks the merge, and posts `local-ci` itself for a change that affects no package or app.
- `script/ci-local` tests the commit you pushed, so commit and push first. Every push needs a run of its own, so push when a change is ready, not after every commit. It, `script/backstop-main`, and every package's and app's `script/cibuild` share build slots (`script/with-build-slot`): at most two build at once on a Mac, or as many as its `LOCAL_RUN_SLOTS` says, and the next waits, saying so.
- If your pull request is still open well after you turned on auto-merge, the `local-ci` status or CI probably failed on it. Read it with `gh pr checks <number>` (and `gh run view <id> --log-failed` for a CI run), fix it on the same branch, push, and run `script/ci-local` again.
- `script/backstop-main` tests `main` on the laptop after merges, against the last commit it passed (`refs/backstop/last-green`), because a pull request is tested against the `main` it was based on. If it fails, it opens an issue: two changes broke each other, so fix `main` before anything else.
- CI's macOS runners test everything on `main` once a day, and on demand with `gh workflow run CI`, to catch what the laptop misses.
- Pull requests are squash-merged, so after one merges, a branch stacked on it cannot be rebased plainly: its old commits conflict with the squashed one. Rebase only your own commits with `git rebase --onto origin/main <old-base-branch>`, or branch afresh from `origin/main` and cherry-pick them. Do not open two pull requests that edit the same lines (a `CHANGELOG.md` entry, an `AGENT.md` section, an expected-failure list): the second conflicts once the first merges. Wait for the first to merge.
- Conformance pass counts may only go up, with one exception: a pull request that fixes the measurement rather than the engine may lower a count. Examples are a runner that counted a test with no checks as a pass, a test counted by two packages, and a test checked before its script ran. Accurate counts matter more than higher ones. The pull request says in its description that it corrects the measurement, which counts drop, and why. A count that drops because the engine got worse is a regression, never a correction.

## Code

Follow [STYLE.md](STYLE.md) for how code is written.

- Swift only. SwiftUI only: no AppKit, no UIKit. Swift Testing only: no XCTest.
- Swift 6 language mode, strict concurrency.
- `script/lint` runs SwiftLint with `--strict` and its default limits: function body 50 lines, type body 250, file 400, cyclomatic complexity 10 (`case` statements are not counted), identifiers 3 to 70 characters, tuples of at most 2 members. Design for them up front: one concept per file, small functions.
- Disable a lint rule inline only for a name that something outside this repo dictates (a two-letter keyword, a spec's own term), on the narrowest scope, and record it as one of your package's decisions. Never to get an ordinary function past a limit.
- Targets: macOS 27+ and iOS/iPadOS 27+, Apple Silicon.
- Use Apple system frameworks for everything that is not the engine itself.
- A package depends on other packages in this repo by relative path, and only when it truly needs to. Prefer a small protocol over a dependency.
- One implementation per algorithm. Every new capability reaches the package that owns the algorithm through a seam. No second implementation, even a temporary one.
- No third-party dependencies without an issue discussing it first.
  Every `Package.resolved` SwiftPM writes is committed, locking each one to a commit; a build that changes one fails `script/cibuild` until the changed file is committed.
- JavaScript in tests and tooling runs in JavaScriptCore: the framework in tests (through `ScriptEngineInterface` when it runs a page), or the `jsc` shell that ships with macOS in offline scripts. Later it runs in our own engine, behind the same interface. No homemade JavaScript interpreters in test targets, no Node, no npm. Reading scripts without running them (JSLexer, JSParser) is fine.
- Python only runs upstream wptserve, through Xcode's `xcrun python3`, in tests and never in the app. No `pip` installs.
- Simple is better than clever. Intention-revealing names, no abbreviations.
- Where a test's input is a file or a document, it is a real fixture file in `Tests/Fixtures/`, not inline content or a mock. Expected-failure lists go in `Tests/ExpectedFailures/`. Both sit beside the test targets, not inside one, so SwiftPM does not warn about unhandled files; tests find them by a path relative to `#filePath`. One sanctioned exception to "no mocks": a package that depends only on a protocol from another package may keep a small fake conformer in its own tests (as `BrowserUI` does with a fake engine).
- Conformance suites (html5lib-tests, test262, web-platform-tests) are never committed. Your package's `script/bootstrap` pins one to a commit and fetches it with `../../script/fetch-suite`; it then appears at `Suites/<name>` in your package. The cache is shared, so a suite folder may also hold folders another package asked for: enumerate only your own, and read no file outside them. Never change the cache by hand (no `git sparse-checkout` or `git checkout` in it): other worktrees' tests are reading it, and only `script/fetch-suite` changes it, by adding folders.
- Keep the conformance ratchet inside your package: a list of expected failures per upstream test file, and a test that fails on an unexpected failure and on an unexpected pass. A pass count can then only go up, and the list shrinks as you go.
- A test that does not pass goes on one of three lists. **Expected failures** (`Tests/ExpectedFailures/`): we are wrong or incomplete. **Upstream errata** (`Tests/UpstreamErrata/`, #1318): upstream's test is wrong. **Support decisions** (#1352): we chose not to support the feature, linking the decision; "not yet" is the default and needs no entry.
- An erratum names the test, what upstream expects, what is correct, the corrected expectation where the format allows one, and the upstream pull request or issue. It needs evidence: spec text, two shipping engines agreeing, or an upstream maintainer agreeing. "Our engine does X" is not enough.
- Anything posted upstream (a pull request, an issue, a comment) goes out under the owner's account. Draft its text in our issue; the owner approves each one before it is posted. Our suite forks stay exact mirrors and are never patched.
- Record each design decision as its own file with `script/decision-add "Title"`, run from your package's or app's folder (or with `--package Name` or `--app Name`): what you chose, what you rejected, and why. Each file sits under the package's `decisions/`, named by its title, so two pull requests never conflict; there is no index to update. A decision that changes is edited in place, and one that no longer holds is deleted. Decide and move on; do not block on a question.
- Write `AGENT.md` and decision files one sentence per line, so that changing a sentence changes one line.
- Plain-text administrative files are Markdown with a `.md` extension.
- Every file ends with a trailing newline, except a fixture whose point is how it ends.
- A Ruby script in a package is linted by RuboCop and needs its execute bit. `mdl` rejects two headings with the same text in one Markdown file.

## Conformance results

Every package with a conformance ratchet commits its numbers, which [the conformance site](https://oncemoreintotheabyss.github.io/spec/) shows: the project's measure of progress. Ratchets run on the `ConformanceRunner` package (read its `AGENT.md`): depend on it from your package's `<Name>ConformanceTests` target, which holds the ratchets apart from the unit tests in `<Name>Tests` (packages made before the split move over one by one), end every case in one `Outcome`, and check each upstream file or directory with `Ratchet(row:)`, which holds it to its expected-failure list and writes its result for the site. A case you do not run yet is a skip with its reason, never left out, so the row's upstream total counts it: they need JavaScript, the DOM, or something else not built. Point the row's `path` at the whole of the spec's suite, not a convenient part, so that a row can only be marked ✅ when the spec is done, and give its `spec`, the spec's shortname in [w3c/browser-specs](https://github.com/w3c/browser-specs), for how mature it is upstream. Rows with the same `name` add up to one spec on the site. Results land in your package's `Tests/ConformanceResults/`, one file per row and path, and are committed: a test fails when a run changes them, and leaves the updated file for you to commit with the change that moved them. The site, built from them by the [oncemoreintotheabyss.github.io](https://github.com/oncemoreintotheabyss/oncemoreintotheabyss.github.io) repo after each merge that changes them and every hour, is never edited by hand. A missing area is a change to `ConformanceRunner`, in its own PR.

No pass counts in `docs/` or in any `AGENT.md`: not passing, run, or upstream totals, and not percentages. They go stale with every ratchet change and make merge conflicts. Say which suites and folders run and why the rest do not, and link to [the conformance site](https://oncemoreintotheabyss.github.io/spec/) for the numbers. Counts live only in the expected-failure lists and the committed results. Journal posts and pull request descriptions may give counts, since they describe a moment.

## Creating a package

Run `script/generate Name`. Do not create one by hand.
