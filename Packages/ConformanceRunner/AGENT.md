# ConformanceRunner

Read the repo's root `AGENT.md` first.
This file adds what is specific to this package.

## Scope

The shared conformance test machinery (component T1, issue 1319): every case ends in one explicit outcome, adapters turn a suite format into cases, and one ratchet engine checks the outcomes against the package's expected-failure list and writes the row record the conformance site reads.
A package with a ratchet depends on it from its test target only.

It runs no suite of its own and judges nothing: the package supplies the adapter (or uses one from here) and a closure that runs one case against its engine.

## Contract

The public API is kept small on purpose; adapters elsewhere (the WPT testharness adapter, issue 1343) build on exactly this.

- `Outcome`: `.error(String)`, `.fail(expected:actual:)`, `.pass`, `.skip(SkipReason)`.
  `Outcome.comparing(expected:actual:)` passes on equal values and fails showing both.
  `isRun` (not a skip) and `isFailure` (fail or error).
- `SkipReason`: `.needsFeature(String)`, `.needsScripting`, `.needsTestServer`, `.notSupported(decision:)` (decided against, with where: issue 1352), `.other(String)`; `description` is the text the report shows.
  A reason with empty text is not given (`isGiven`).
- `TestCase<Input>`: a stable `id`, the `input` the package runs, and an optional `standing`, which its `CaseResult` keeps.
  `CaseID.oneLine(_:...)` joins parts with a spaced vertical bar and escapes what cannot sit on one line of a list.
- `SuiteAdapter`: `cases() throws -> [TestCase<Input>]`, every case of one upstream file or directory, in suite order, skipped ones included.
  `corrected(_:by:)` makes the case an `Erratum` corrects, or nil (the default) when the format cannot state one.
- `JSONDataFile<Entry: Decodable>(file:preparing:id:)`: the adapter for a JSON data file whose top level is an array of cases; strings in the array are comments.
  A repeated ID gets a space and `(2)`, `(3)`, … in suite order.
  An erratum's `corrected` is the whole case as it should read.
- `ReportRow(name:area:suite:path:spec:standing:isHomeGrown:)`: the report row and the upstream file or directory it measures.
  `isHomeGrown` marks a row of tests written in this repo: its `suite` is a folder in the package's `Tests/Fixtures/`, its record's `revision` is `home-grown`, and its record says `homeGrown`, so the site can mark it.
  Once its tests are upstreamed, the row moves to the upstream suite and drops the mark.
  `ReportRow.Area` lists the report's areas; `infra` is for the Infra Standard's rows, and `xml` for XML 1.0 and Namespaces in XML.
  `spec`, optional, is the browser-specs shortname of the spec the row measures, which the report uses to show the spec's standing upstream.
  `standing`, optional, is the standing of every case that gives none of its own.
- `CaseStanding`: `.proposal` (a test262 feature below stage 4, or `staging/`) or `.tentative` (web-platform-tests' `.tentative.` files and `tentative/` folders), for a case whose standing differs from its row's spec.
  `CaseStanding(webPlatformTestPath:)` reads a web-platform-tests path; a package passes it as the row's `standing` for a file, or as each case's for a directory.
  `CaseResult(id:outcome:standing:)` and `TestCase(id:input:standing:)` carry a case's own.
- `PackageFolders`: `Suites/`, `Tests/ExpectedFailures/`, `Tests/UpstreamErrata/`, `Tests/SupportDecisions/`, `Tests/ConformanceResults/`, and `Tests/Fixtures/` of a package.
  `PackageFolders(containing: #filePath)` finds the package; `upstream(_:)` is a row's file in its suite; `expectedFailureList(for:)` is `Tests/ExpectedFailures/<suite>/<path>.txt`; `upstreamErrataList(for:)` is `Tests/UpstreamErrata/<suite>/<path>.json`; `supportDecisionList(for:)` is `Tests/SupportDecisions/<suite>/<path>.json`.
  `keepingLists(under:)` is for two checks of the same files, such as JSLexer's `Tokenize` and `Reject`: each keeps its lists in `Tests/ExpectedFailures/<name>/<suite>/<path>.txt`.
  `listedPaths(inSuite:)` is every path with a list, for a runner with a row per directory to check the directories that left upstream too.
- `Erratum`: one entry of an errata list, decoded from JSON: `id`, `upstreamExpects`, `correct`, `evidence`, an optional `link` (the upstream issue or pull request), and an optional `corrected` (a `JSONValue`; `corrected(as:)` decodes it).
- `SupportDecision`: one entry of a support-decision list, decoded from JSON: `id`, `supported` (`isSupported`), and `decision` (where it was decided: an issue, or a file in the package's `decisions/`).
  A case decided against (`"supported": false`) is not run, and is reported as `.skip(.notSupported(decision:))`.
  A case supported ahead of its standard (`"supported": true`) runs as any other; its entry puts the decision on record.
  "Not yet" is the default and needs no entry.
- `Ratchet(row:)` (for the package of the calling file) or `Ratchet(row:folders:environment:)`.
  Callers import Testing: `run` and `check` take a `SourceLocation`.
  Set `isReported = false` for a file another package reports: it is checked, and no record is written.
- `Ratchet.run(_:_:)` runs every case of an adapter through an `async throws` closure returning an `Outcome`, then checks.
  A case that fails without being listed is run once more first; if it then passes, it passes with a warning naming it as flaky.
  A thrown error is an error outcome; an adapter that throws or finds nothing is one error with the row's path as its ID.
  A case with an erratum runs twice: as upstream states it, where it must not pass, and as corrected, which gives its outcome; with no correction it is skipped.
- `Ratchet.check(_:errata:)` takes `[CaseResult]` (`id`, `outcome`) found some other way, for a runner whose cases are only known once a page has run.
  They must be every case of the row, with errata already applied; `errata` is how many.
  A case decided against is reported as skipped, whatever its outcome.
  `check(_:errata:sourceLocation:retryingWith:)`, async, takes a closure that runs the row again: called once when a case failed without being listed, its outcomes stand in for those cases' where they pass.
- Both write the record before checking and record a Swift Testing issue for each problem: an unlisted failure or error, a listed case that passes, is skipped, or names no case, an ID used twice, (in CI) a skip without a reason, an erratum whose case passes as upstream states it, an erratum that names no case, a support decision that names no case, results that differ from the committed record, and (in CI) a row with no committed record.
- `RatchetEnvironment`: the shared switches, read from the environment (`.current`) or given (`init(mode:isStrict:isVerbose:)`).
  `CONFORMANCE_RATCHET=tighten` drops cases that no longer fail from the list; `CONFORMANCE_RATCHET=record` rewrites the list from the current failures.
  `CI` (anything but empty, `0`, or `false`) is strict mode.
  `CONFORMANCE_REQUIRE_TEST_SERVER=1` makes a `needsTestServer` skip an error.
  `CONFORMANCE_VERBOSE=1` prints every failure with its details.
- A case that needs web-platform-tests' server returns `.skip(.needsTestServer)` when the server is not reachable; the ratchet turns that into an error where the server is required.

### Coverage checks

A coverage check holds what a package implements to an upstream list of what exists, so a gap cannot go quiet (#3437).
It is new measurement, not a ratchet: it writes no record and changes no pass count.

- `Webref(folders:)` reads w3c/webref's curated data at `Suites/webref/ed/`.
  A package with a coverage check pins it in its `script/bootstrap` at the commit and folders this package's bootstrap does, so the shared cache holds one copy.
  `cssProperties()` is every CSS property with the spec that defines it, as `ed/css.json` links it; `elements()` every element of `ed/elements/` with its spec and interface; `elementAttributes(inSpec:)` a spec's `element-attr` definitions in `ed/dfns/`, with what each is `for` (elements, or a set such as `global`); `interfaces(exposedOn:)` every interface, namespace, and callback interface with constants that `ed/idlparsed/` exposes on a global, with its named members from its partials and included mixins, each with the spec that declares it.
  Specs are named by their file in `ed/`, which is the shortname, such as `css-text-4`, `html`, `SVG2`.
- `CoverageFeature(id:module:)`: one feature upstream defines and the spec module whose gap list names it.
- `CoverageCheck(name:upstream:implemented:)` (for the package of the calling file) or `CoverageCheck(name:upstream:implemented:folders:environment:)`; `check()` records a Swift Testing issue per `CoverageProblem`, and `problems()` returns them.
- Gap lists are `Tests/CoverageGaps/<name>/<module>.txt` (`PackageFolders.coverageGaps`), one `CoverageGap` per line: the feature, a space, and an issue (`#3432`) or a support decision in the package's `decisions/` (`decisions/<file>.md`, `PackageFolders.decisions`).
- A problem is a feature neither implemented nor listed, a listed feature that is implemented, not upstream, or in another module's list, a feature listed twice, an entry with neither an issue nor a decision, and a decision file that does not exist.
- `CONFORMANCE_RATCHET=tighten` drops the entries that no longer belong; `CONFORMANCE_RATCHET=record` also moves entries to their module's list and adds each unlisted gap with no reference, which still fails until someone names its issue or decision.

### The record

One JSON file per row and path in `Tests/ConformanceResults/`, committed, named after the row's name and path with a digest of both, as the retired `ConformanceResult` template named it.
Its fields are `area`, `name`, `package`, `path`, `revision`, `suite`, `passing`, `total`, `expectedFailures`, `upstreamTotal`, `errata`, `errors`, `skipped`, `skipReasons` (count per reason text), `spec` when the row names one, `standings` when any case has a standing, and `homeGrown` (true) for a home-grown row.
`total` is the cases run (pass, fail, error); `passing` the passes; `upstreamTotal` adds the skips.
`standings` gives, for each standing its cases have (`proposal`, `tentative`), their own `passing`, `total`, and `upstreamTotal`; those cases are in the row's counts too, so the report subtracts them for conformance to the standard.
Every run writes it, so a check whose results changed fails and leaves the updated file to commit.

## Conformance

None of its own: its tests run hand-written fixtures in `Tests/Fixtures/`, where `LinkedSuites/sample` is a symbolic link to `Checkouts/0123abc` as `script/fetch-suite` links a pinned suite, and `Webref/` holds a few files in webref's layout.
`script/bootstrap` pins webref so that `PinnedWebrefTests` can check the readers against the real data.
webref has no fork under the project's organization yet, so `script/fetch-suite` fetches it from w3c/webref.

## Decisions

Each decision is its own file in `decisions/`, added with `script/decision-add "Title"`: what was chosen, what was rejected, and why.
