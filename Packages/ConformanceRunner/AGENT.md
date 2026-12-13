# ConformanceRunner

Read the repo's root `AGENT.md` first. This file adds what is specific to this package.

## Scope

The shared conformance test machinery (component T1, issue 1319): every case ends in one explicit outcome, adapters turn a suite format into cases, and one ratchet engine checks the outcomes against the package's expected-failure list and writes the row record for `project/CONFORMANCE.md`. A package with a ratchet depends on it from its test target only.

It runs no suite of its own and judges nothing: the package supplies the adapter (or uses one from here) and a closure that runs one case against its engine.

## Contract

The public API is kept small on purpose; adapters elsewhere (the WPT testharness adapter, issue 1343) build on exactly this.

- `Outcome`: `.error(String)`, `.fail(expected:actual:)`, `.pass`, `.skip(SkipReason)`. `Outcome.comparing(expected:actual:)` passes on equal values and fails showing both. `isRun` (not a skip) and `isFailure` (fail or error).
- `SkipReason`: `.needsFeature(String)`, `.needsScripting`, `.needsTestServer`, `.other(String)`; `description` is the text the report shows. A reason with empty text is not given (`isGiven`).
- `TestCase<Input>`: a stable `id` and the `input` the package runs. `CaseID.oneLine(_:...)` joins parts with a spaced vertical bar and escapes what cannot sit on one line of a list.
- `SuiteAdapter`: `cases() throws -> [TestCase<Input>]`, every case of one upstream file or directory, in suite order, skipped ones included.
- `JSONDataFile<Entry: Decodable>(file:preparing:id:)`: the adapter for a JSON data file whose top level is an array of cases; strings in the array are comments. A repeated ID gets a space and `(2)`, `(3)`, … in suite order.
- `ReportRow(name:area:suite:path:)`: the report row and the upstream file or directory it measures. `ReportRow.Area` matches the template's areas.
- `PackageFolders`: `Suites/`, `Tests/ExpectedFailures/`, and `.build/conformance/` of a package. `PackageFolders(containing: #filePath)` finds the package; `upstream(_:)` is a row's file in its suite; `expectedFailureList(for:)` is `Tests/ExpectedFailures/<suite>/<path>.txt`.
- `Ratchet(row:)` (for the package of the calling file) or `Ratchet(row:folders:environment:)`.
- `Ratchet.run(_:_:)` runs every case of an adapter through an `async throws` closure returning an `Outcome`, then checks. A thrown error is an error outcome; an adapter that throws or finds nothing is one error with the row's path as its ID.
- `Ratchet.check(_:)` takes `[CaseResult]` (`id`, `outcome`) found some other way, for a runner whose cases are only known once a page has run. They must be every case of the row.
- Both write the record before checking and record a Swift Testing issue for each problem: an unlisted failure or error, a listed case that passes, is skipped, or names no case, an ID used twice, and (in CI) a skip without a reason.
- `RatchetEnvironment`: the shared switches, read from the environment (`.current`) or given (`init(mode:isStrict:isVerbose:)`). `CONFORMANCE_RATCHET=tighten` drops cases that no longer fail from the list; `CONFORMANCE_RATCHET=record` rewrites the list from the current failures. `CI` (anything but empty, `0`, or `false`) is strict mode. `CONFORMANCE_VERBOSE=1` prints every failure with its details.

### The record

One JSON file per row and path in `.build/conformance/`, named as `Templates/Conformance/ConformanceResult.swift` names it, so a ported ratchet overwrites its old file. It has the template's fields plus `errors`, `skipped`, and `skipReasons` (count per reason text). `total` is the cases run (pass, fail, error); `passing` the passes; `upstreamTotal` adds the skips.

## Conformance

None of its own: its tests run hand-written fixtures in `Tests/Fixtures/`, where `LinkedSuites/sample` is a symbolic link to `Checkouts/0123abc` as `script/fetch-suite` links a pinned suite.

## Decisions

Newest first. What was chosen, what was rejected, and why.

- **The library imports Swift Testing** and records issues itself, so a ratchet cannot be run without being checked. Rejected: returning a verdict for each caller to assert, which a caller can forget.
- **An expected-failure list names fails and errors alike.** A case that throws in the engine is a known gap as much as a wrong answer. A skipped case on the list is stale: skips are counted apart, never as failures.
- **Errors count in `total` but not in `passing`;** skips count only in `upstreamTotal`. So a crash lowers the percentage, and a skip shows as not run yet rather than as failing.
- **Repeated IDs are numbered by the adapter, not merged.** Upstream data files repeat inputs; one name for two cases makes a list entry ambiguous. Rejected: failing on a repeated ID, which would make each package invent its own disambiguation.
