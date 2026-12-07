# FormEncoding

Read the repo's root `AGENT.md` first. This file adds what is specific to this package.

## Scope

The encodings a form submission sends its entry list in, as HTML defines them: `application/x-www-form-urlencoded` (the URL Standard's serializer), `multipart/form-data` (RFC 7578, with HTML's escaping), and `text/plain`, with HTML's conversion to name-value pairs and newline normalization. UTF-8 only. Part of component E16 (Document) in `project/PLAN.md`, kept apart because it needs no DOM.

Not in scope: building the entry list from a form's controls (that needs the DOM and control state), choosing the method, action, and target, and navigating (the engine's job), and legacy encodings other than UTF-8.

## Contract

Exposed, all `Sendable` values:

- `FormEntry` (`name`, and a `Value`: `.string` or `.file`) and `FormFile` (`name`, `type`, `bytes`): an entry list.
- `URLEncodedForm(_:)` with `body` (a `String`) and `contentType`.
- `MultipartForm(_:boundary:)` with `body` (bytes), `boundary`, and `contentType` (`multipart/form-data; boundary=...`); a new random boundary when none is given.
- `PlainTextForm(_:)` with `body` and `contentType`.

Consumed: nothing from this repo. The standard library only.

## Conformance

No upstream suite fits: web-platform-tests checks these encodings through `URLSearchParams`, `FormData`, and form submission in a browser, which needs JavaScript or a running engine. The tests are hand-written from the standards' algorithms, one file per encoding.

## Decisions

Newest first. What was chosen, what was rejected, and why.

- A package of its own (issue 418) rather than code in WebURL (whose scope leaves out `application/x-www-form-urlencoded`), Fetch (which sends bodies but does not build them), or an engine package (the encodings are the same for every engine and need no DOM).
- Escaping and newline handling work on Unicode scalars, not `Character`s: Swift holds CR LF as one `Character`, so replacing `\n` by `Character` misses it.
- UTF-8 only. HTML encodes with the form's `accept-charset` or the document's encoding; every document the Swift engine makes is UTF-8 or windows-1252, and the latter's forms are rare enough to wait.
