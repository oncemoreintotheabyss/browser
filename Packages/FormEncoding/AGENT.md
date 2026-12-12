# FormEncoding

Read the repo's root `AGENT.md` first. This file adds what is specific to this package.

## Scope

The encodings a form submission sends its entry list in, as HTML defines them: `application/x-www-form-urlencoded` (the URL Standard's serializer), `multipart/form-data` (RFC 7578, with HTML's escaping), and `text/plain`, with HTML's conversion to name-value pairs and newline normalization. Also the URL Standard's `application/x-www-form-urlencoded` parser, and the list behind its `URLSearchParams` interface with that interface's operations. UTF-8 only. Part of component E16 (Document) in `project/PLAN.md`, kept apart because it needs no DOM.

Not in scope: building the entry list from a form's controls (that needs the DOM and control state), choosing the method, action, and target, and navigating (the engine's job), and legacy encodings other than UTF-8.

## Contract

Exposed, all `Sendable` values:

- `FormEntry` (`name`, and a `Value`: `.string` or `.file`) and `FormFile` (`name`, `type`, `bytes`): an entry list.
- `URLEncodedForm(_:)` with `body` (a `String`) and `contentType`.
- `MultipartForm(_:boundary:)` with `body` (bytes), `boundary`, and `contentType` (`multipart/form-data; boundary=...`); a new random boundary when none is given.
- `PlainTextForm(_:)` with `body` and `contentType`.
- `URLSearchParams`: `init()`, `init(_:)` from a query string (one leading `?` removed) or from a list of `URLSearchParams.Pair` (`name`, `value`); `list`, `size`, `serialized`; `append(name:value:)`, `delete(name:value:)`, `get(_:)`, `getAll(_:)`, `has(name:value:)`, `set(name:value:)`, `sort()`. Names and values compare code point by code point.

Consumed: nothing from this repo. The standard library only. The tests use WebURL.

## Conformance

The form encodings have no upstream suite that fits: web-platform-tests checks them through `FormData` and form submission in a browser, which needs JavaScript or a running engine. Their tests are hand-written from the standards' algorithms, one file per encoding.

`URLSearchParams` and the urlencoded parser run the subtests of web-platform-tests' `url/urlencoded-parser.any.js` and `url/urlsearchparams-*.any.js` that need no JavaScript binding, `FormData`, or Fetch body, ported by hand into `Tests/FormEncodingTests/WPT/`, one file per upstream file. The subtests that link a `URLSearchParams` to a URL's `searchParams` go through `LinkedURL`, a copy of WebURL's test helper of that name. Each port lists what it leaves out. `script/bootstrap` fetches the `url` folder at WebURL's pinned commit only so that the tests can check every ported file exists and the conformance report can name the commit. The ratchet reports each file as `wpt url URLSearchParams`, with the file's whole subtest count as its upstream total; expected failures would go in `Tests/ExpectedFailures/<upstream file>.txt`, and there are none.

| Upstream file | Passing | Ported | Upstream |
| --- | ---: | ---: | ---: |
| `urlencoded-parser.any.js` | 35 | 35 | 105 |
| `urlsearchparams-append.any.js` | 4 | 4 | 4 |
| `urlsearchparams-constructor.any.js` | 19 | 19 | 32 |
| `urlsearchparams-delete.any.js` | 8 | 8 | 8 |
| `urlsearchparams-foreach.any.js` | 7 | 7 | 8 |
| `urlsearchparams-get.any.js` | 2 | 2 | 2 |
| `urlsearchparams-getall.any.js` | 2 | 2 | 2 |
| `urlsearchparams-has.any.js` | 4 | 4 | 4 |
| `urlsearchparams-set.any.js` | 2 | 2 | 2 |
| `urlsearchparams-size.any.js` | 4 | 4 | 4 |
| `urlsearchparams-sort.any.js` | 17 | 17 | 17 |
| `urlsearchparams-stringifier.any.js` | 15 | 15 | 15 |

## Decisions

Newest first. What was chosen, what was rejected, and why.

- The URL-linked subtests (issue 1077) run through a copy of WebURL's `LinkedURL` in this package's tests, with a test-only dependency on WebURL. WebURL's tests depend on this package too; SwiftPM accepts the package-level cycle because no target depends on itself. Rejected: sharing one `LinkedURL` from a package of its own, for about forty lines. A `for...of` loop is `LinkedURL.forOf`, which reads the list at the next index each step as WebIDL's pair iterator does.
- `URLSearchParams` lives here (issue 813), beside the urlencoded serializer it shares, as a value with no link to a URL. The URL Standard's "update steps" between a URL and its query object are left to whoever binds the two (the JavaScript bindings, with WebURL); WebURL's scope leaves `URLSearchParams` out, and this package depends on nothing. Rejected: a package of its own, for one type over this package's parser and serializer.
- The WPT subtests are ported by hand rather than run in JavaScript: there is no binding yet. A port writes the arguments as WebIDL would convert them (`1` and `null` become `"1"` and `"null"`; `undefined` for an optional value becomes `nil`), so subtests whose point is the list survive and those whose point is the binding (prototypes, records, iterators, `TypeError`s) are left out. Upstream totals are written in each port, counted at the pinned commit; moving the pin means recounting them.
- Sorting compares names by UTF-16 code unit, as the standard says, and keeps equal names in order with an explicit tie-break on position rather than relying on the sort being stable.

- A package of its own (issue 418) rather than code in WebURL (whose scope leaves out `application/x-www-form-urlencoded`), Fetch (which sends bodies but does not build them), or an engine package (the encodings are the same for every engine and need no DOM).
- Escaping and newline handling work on Unicode scalars, not `Character`s: Swift holds CR LF as one `Character`, so replacing `\n` by `Character` misses it.
- UTF-8 only. HTML encodes with the form's `accept-charset` or the document's encoding; every document the Swift engine makes is UTF-8 or windows-1252, and the latter's forms are rare enough to wait.
