# FormEncoding

Read the repo's root `AGENT.md` first.
This file adds what is specific to this package.

## Scope

The encodings a form submission sends its entry list in, as HTML defines them: `application/x-www-form-urlencoded` (the URL Standard's serializer), `multipart/form-data` (RFC 7578, with HTML's escaping), and `text/plain`, with HTML's conversion to name-value pairs and newline normalization.
Also the URL Standard's `application/x-www-form-urlencoded` parser, and the list behind its `URLSearchParams` interface with that interface's operations.
UTF-8 only.
Part of component E16 (Document) in `project/PLAN.md`, kept apart because it needs no DOM.

Not in scope: building the entry list from a form's controls (that needs the DOM and control state), choosing the method, action, and target, and navigating (the engine's job), and legacy encodings other than UTF-8.

## Contract

Exposed, all `Sendable` values:

- `FormEntry` (`name`, and a `Value`: `.string` or `.file`) and `FormFile` (`name`, `type`, `bytes`): an entry list.
- `URLEncodedForm(_:)` with `body` (a `String`) and `contentType`.
- `MultipartForm(_:boundary:)` with `body` (bytes), `boundary`, and `contentType` (`multipart/form-data; boundary=...`); a new random boundary when none is given.
- `PlainTextForm(_:)` with `body` and `contentType`.
- `URLSearchParams`: `init()`, `init(_:)` from a query string (one leading `?` removed) or from a list of `URLSearchParams.Pair` (`name`, `value`), `init(urlEncoded:)` from bytes (nothing removed, for a body); `list`, `size`, `serialized`; `append(name:value:)`, `delete(name:value:)`, `get(_:)`, `getAll(_:)`, `has(name:value:)`, `set(name:value:)`, `sort()`.
  Names and values compare code point by code point.

Consumed: nothing from this repo.
The standard library only.
The tests use WebURL.

## Conformance

The form encodings have no upstream suite that fits: web-platform-tests checks them through `FormData` and form submission in a browser, which needs JavaScript or a running engine.
Their tests are hand-written from the standards' algorithms, one file per encoding.

`URLSearchParams` and the urlencoded parser run the subtests of web-platform-tests' `url/urlencoded-parser.any.js` and `url/urlsearchparams-*.any.js` that need no JavaScript binding, `FormData`, or Fetch body, ported by hand into `Tests/FormEncodingTests/WPT/`, one file per upstream file.
The subtests that link a `URLSearchParams` to a URL's `searchParams` go through `LinkedURL`, a copy of WebURL's test helper of that name.
Each port lists what it leaves out.
`script/bootstrap` fetches the `url` folder at WebURL's pinned commit so that the tests can find each ported file's upstream subtests and the conformance report can name the commit.
The ratchet is ConformanceRunner's: a file's cases are its upstream subtests, named by `WPTSubtests` (a test-only dependency), the ported ones run and the rest skipped, and a ported subtest whose name upstream does not have fails the test.
It reports each file as `wpt url URLSearchParams`; expected failures would go in `Tests/ExpectedFailures/wpt/url/<upstream file>.txt`, and there are none.

How many are ported and how many pass is on [the conformance site's "wpt url URLSearchParams" page](https://oncemoreintotheabyss.github.io/browser/spec/url/wpt-url-urlsearchparams/).

## Decisions

Each decision is its own file in `decisions/`, added with `script/decision-add "Title"`: what was chosen, what was rejected, and why.
