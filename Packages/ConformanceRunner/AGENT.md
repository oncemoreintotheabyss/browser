# ConformanceRunner

Read the repo's root `AGENT.md` first. This file adds what is specific to this package.

## Scope

The shared conformance test machinery (component T1, issue 1319): every case ends in one explicit outcome, adapters turn a suite format into cases, and one ratchet engine checks the outcomes against the package's expected-failure list and writes the row record for `project/CONFORMANCE.md`. A package with a ratchet depends on it from its test target only.

It runs no suite of its own and judges nothing: the package supplies the adapter (or uses one from here) and a closure that runs one case against its engine.

## Contract

The public API is kept small on purpose; adapters elsewhere (the WPT testharness adapter, issue 1343) build on exactly this.

- `Outcome`: `.error(String)`, `.fail(expected:actual:)`, `.pass`, `.skip(SkipReason)`. `Outcome.comparing(expected:actual:)` passes on equal values and fails showing both. `isRun` (not a skip) and `isFailure` (fail or error).
- `SkipReason`: `.needsFeature(String)`, `.needsScripting`, `.needsTestServer`, `.notSupported(decision:)` (decided against, with where: issue 1352), `.other(String)`; `description` is the text the report shows. A reason with empty text is not given (`isGiven`).
- `TestCase<Input>`: a stable `id` and the `input` the package runs. `CaseID.oneLine(_:...)` joins parts with a spaced vertical bar and escapes what cannot sit on one line of a list.
- `SuiteAdapter`: `cases() throws -> [TestCase<Input>]`, every case of one upstream file or directory, in suite order, skipped ones included. `corrected(_:by:)` makes the case an `Erratum` corrects, or nil (the default) when the format cannot state one.
- `JSONDataFile<Entry: Decodable>(file:preparing:id:)`: the adapter for a JSON data file whose top level is an array of cases; strings in the array are comments. A repeated ID gets a space and `(2)`, `(3)`, … in suite order. An erratum's `corrected` is the whole case as it should read.
- `ReportRow(name:area:suite:path:spec:)`: the report row and the upstream file or directory it measures. `ReportRow.Area` lists the report's areas. `spec`, optional, is the browser-specs shortname of the spec the row measures, which the report uses to show the spec's standing upstream.
- `PackageFolders`: `Suites/`, `Tests/ExpectedFailures/`, `Tests/UpstreamErrata/`, and `.build/conformance/` of a package. `PackageFolders(containing: #filePath)` finds the package; `upstream(_:)` is a row's file in its suite; `expectedFailureList(for:)` is `Tests/ExpectedFailures/<suite>/<path>.txt`; `upstreamErrataList(for:)` is `Tests/UpstreamErrata/<suite>/<path>.json`. `keepingLists(under:)` is for two checks of the same files, such as JSLexer's `Tokenize` and `Reject`: each keeps its lists in `Tests/ExpectedFailures/<name>/<suite>/<path>.txt`. `listedPaths(inSuite:)` is every path with a list, for a runner with a row per directory to check the directories that left upstream too.
- `Erratum`: one entry of an errata list, decoded from JSON: `id`, `upstreamExpects`, `correct`, `evidence`, an optional `link` (the upstream issue or pull request), and an optional `corrected` (a `JSONValue`; `corrected(as:)` decodes it).
- `Ratchet(row:)` (for the package of the calling file) or `Ratchet(row:folders:environment:)`. Callers import Testing: `run` and `check` take a `SourceLocation`. Set `isReported = false` for a file another package reports: it is checked, and no record is written.
- `Ratchet.run(_:_:)` runs every case of an adapter through an `async throws` closure returning an `Outcome`, then checks. A thrown error is an error outcome; an adapter that throws or finds nothing is one error with the row's path as its ID. A case with an erratum runs twice: as upstream states it, where it must not pass, and as corrected, which gives its outcome; with no correction it is skipped.
- `Ratchet.check(_:errata:)` takes `[CaseResult]` (`id`, `outcome`) found some other way, for a runner whose cases are only known once a page has run. They must be every case of the row, with errata already applied; `errata` is how many.
- Both write the record before checking and record a Swift Testing issue for each problem: an unlisted failure or error, a listed case that passes, is skipped, or names no case, an ID used twice, (in CI) a skip without a reason, an erratum whose case passes as upstream states it, and an erratum that names no case.
- `RatchetEnvironment`: the shared switches, read from the environment (`.current`) or given (`init(mode:isStrict:isVerbose:)`). `CONFORMANCE_RATCHET=tighten` drops cases that no longer fail from the list; `CONFORMANCE_RATCHET=record` rewrites the list from the current failures. `CI` (anything but empty, `0`, or `false`) is strict mode. `CONFORMANCE_REQUIRE_TEST_SERVER=1` makes a `needsTestServer` skip an error. `CONFORMANCE_VERBOSE=1` prints every failure with its details.
- A case that needs web-platform-tests' server returns `.skip(.needsTestServer)` when the server is not reachable; the ratchet turns that into an error where the server is required.

### The record

One JSON file per row and path in `.build/conformance/`, named after the row's name and path with a digest of both, as the retired `ConformanceResult` template named it. Its fields are `area`, `name`, `package`, `path`, `revision`, `suite`, `passing`, `total`, `expectedFailures`, `upstreamTotal`, `errata`, `errors`, `skipped`, `skipReasons` (count per reason text), and `spec` when the row names one. `total` is the cases run (pass, fail, error); `passing` the passes; `upstreamTotal` adds the skips.

## Conformance

None of its own: its tests run hand-written fixtures in `Tests/Fixtures/`, where `LinkedSuites/sample` is a symbolic link to `Checkouts/0123abc` as `script/fetch-suite` links a pinned suite.

## Decisions

Newest first. What was chosen, what was rejected, and why.

- **Requiring the test server is its own switch, not `CI`.** Issue 1367 asked for the same switch as reasonless skips, but CI runs no server yet, so tying it to `CI` would turn every needs-server case red in CI the day its package is ported. CI sets `CONFORMANCE_REQUIRE_TEST_SERVER=1` in the same change that starts the server (issue 1003).

- **Errata lists are JSON, not text.** An erratum carries prose (what upstream expects, what is correct, the evidence), a link, and a correction in the suite's own shape; a text line holds none of that. The correction is kept as a `JSONValue` and decoded by the adapter, so the engine stays format-blind.
- **An erratum's case passing as upstream states it fails the test** rather than quietly counting: it means the pin moved past an upstream fix, and the erratum should be deleted.
- **The WPT check-layout adapter stays in Layout.** Its discovery needs WPTSubtests (and through it HTMLParser), and its run needs Layout's whole pipeline; moving it here would give every ratchet package those dependencies.

- **The library imports Swift Testing** and records issues itself, so a ratchet cannot be run without being checked. Rejected: returning a verdict for each caller to assert, which a caller can forget.
- **An expected-failure list names fails and errors alike.** A case that throws in the engine is a known gap as much as a wrong answer. A skipped case on the list is stale: skips are counted apart, never as failures.
- **Errors count in `total` but not in `passing`;** skips count only in `upstreamTotal`. So a crash lowers the percentage, and a skip shows as not run yet rather than as failing.
- **Repeated IDs are numbered by the adapter, not merged.** Upstream data files repeat inputs; one name for two cases makes a list entry ambiguous. Rejected: failing on a repeated ID, which would make each package invent its own disambiguation.
