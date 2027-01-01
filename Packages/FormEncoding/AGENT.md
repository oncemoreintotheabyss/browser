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

For pages: `PageForms`, in a product of its own, `DocumentForms`, is `ScriptEngineInterface`'s `FormEntryEncoding` over these encodings, which a page's `URLSearchParams` and form bodies go through.

Consumed: `Infra`, for "is" and "code unit less than".
Otherwise the standard library only.
The tests use WebURL, and to run pages, WPTTestharness, JavaScriptCoreEngine, Fetch, and MIMESniffing.

## Conformance

The form encodings have no upstream suite that fits: web-platform-tests checks them through `FormData` and form submission in a browser, which needs JavaScript or a running engine.
Their tests are hand-written from the standards' algorithms, one file per encoding.

`URLSearchParams` and the urlencoded parser are measured by web-platform-tests' `url/urlencoded-parser.any.js` and `url/urlsearchparams-*.any.js`, which `URLSearchParamsPageTests` runs whole through WPTTestharness, in JavaScriptCore.
The page's `URLSearchParams` and form bodies reach this package through `PageForms`, its `URL` reaches WebURL through `PageURLs`, and its `Request` and `Response` reach Fetch's header rules and MIMESniffing's parser through `PageHeaderRules` and `PageMIMETypes`.
`script/bootstrap` fetches the `url` and `resources` folders at WebURL's pinned commit.
The ratchet is ConformanceRunner's: a file's cases are its upstream subtests, named by `WPTSubtests`, the page's results matched to them by name, a subtest the page does not register skipped, and the harness's own case added when it does not complete cleanly.
Subtests are counted from scripts read only from the folders `script/bootstrap` fetches (`WPTRatchet.fetchedFolders`); a file whose helper lies outside them counts as a lower bound.
It reports each file as `wpt url URLSearchParams`; expected failures would go in `Tests/ExpectedFailures/wpt/url/<upstream file>.txt`, and there are none.

The subtests that need no binding are also ported by hand into `Tests/FormEncodingTests/WPT/`, one file per upstream file, and checked directly against this package's `URLSearchParams` without being reported.
The ones that link a `URLSearchParams` to a URL's `searchParams` go through `LinkedURL`, a copy of WebURL's test helper of that name.

How many pass is on [the conformance site's "wpt url URLSearchParams" page](https://oncemoreintotheabyss.github.io/browser/spec/url/wpt-url-urlsearchparams/).

## Decisions

Each decision is its own file in `decisions/`, added with `script/decision-add "Title"`: what was chosen, what was rejected, and why.
