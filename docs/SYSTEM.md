# The system

A web browser, a rendering engine, and a JavaScript engine, written in Swift for macOS and iOS/iPadOS on Apple Silicon.

This page is the map. Each area has its own page with what works, what does not, and why things are the way they are. For the day-by-day story, read the [journal](JOURNAL.md). For conformance numbers, read [`project/CONFORMANCE.md`](../project/CONFORMANCE.md). For the plan and milestones, read [`project/PLAN.md`](../project/PLAN.md).

Every package also has an `AGENT.md` with its contract, its decisions, and its gaps. Those are written for whoever works on the package next; these pages are written for someone who wants to understand the whole.

## Status in one paragraph

The app is a working browser with tabs, windows, history, bookmarks, and settings, and it can show a page with either WebKit or the project's own engine, chosen per tab. The project's own engine loads simple static pages over HTTP and HTTPS, styles them, lays them out, paints them, scrolls, and follows links. It runs no JavaScript yet: the JavaScript engine exists and runs most of the language, and much of the standard library (Promise, Proxy, Date, BigInt, and typed arrays are still missing), but is not connected to the page. See [the app](app.md), [HTML](html.md), [CSS](css.md), [layout and paint](layout-and-paint.md), [text](text.md), [JavaScript](javascript.md), and [networking](networking.md).

## How a page gets on screen

```text
URL
 │  Fetch (HTTP/1.1 on Network.framework, redirects, data:, file:)
 ▼
bytes ── DocumentLoader: sniff the encoding, decode (TextEncoding)
 ▼
text ─── HTMLParser: tokenizer, then tree builder emitting events
 ▼
events ─ DocumentParser: apply the events to a DOMTree
 ▼
DOM ──── Style: user-agent and page stylesheets, cascade, computed values
 ▼
StyleOutput (the styled tree)
 ▼
Layout: box tree, block and inline layout, floats (text through Typesetting)
 ▼
fragment tree
 ▼
Paint: painting order, stacking contexts
 ▼
DisplayList (plain-data drawing commands)
 ▼
Raster: CoreGraphics and CoreText, in bands, off the main actor
 ▼
pixels in SwiftEngine's scroll view, or a PNG from render-page
```

## How JavaScript runs (not yet connected to pages)

```text
source ─ JSLexer ─ JSParser (syntax tree and scope analysis, regexes via JSRegExp)
 ▼
JSBytecode: register bytecode
 ▼
JSInterpreter on JSHeap (NaN-boxed values, mark-sweep garbage collector)
```

`EventLoop` models the HTML event loop the interpreter and the page will share, and `WebIDL` parses the interface definitions the DOM bindings will be generated from. Neither is wired in yet.

## Packages

Every component is its own Swift package under `Packages/`. Status: **works** means it does its job for the pages and programs tried so far; **partial** means a known large part is missing; **groundwork** means built and tested but not used by anything yet.

| Package           | Area             | What it does                                                   | Status                       |
| ----------------- | ---------------- | -------------------------------------------------------------- | ---------------------------- |
| `EngineInterface` | App              | The protocol every engine implements; the app talks only to it | works                        |
| `WebKitEngine`    | App              | WebKit behind `EngineInterface`                                | works                        |
| `SwiftEngine`     | App              | The project's own engine behind `EngineInterface`              | partial                      |
| `BrowserUI`       | App              | Windows, tabs, address bar, menus, settings                    | works                        |
| `BrowserData`     | App              | History, bookmarks, sessions, settings on SQLite               | works                        |
| `WebURL`          | Networking       | WHATWG URL parsing                                             | works                        |
| `TextEncoding`    | Networking       | Every WHATWG Encoding decoder                                  | works                        |
| `MIMESniffing`    | Networking       | MIME types and the MIME Sniffing standard                      | works                        |
| `Fetch`           | Networking       | Requests, responses, redirects, its own HTTP/1.1               | partial                      |
| `Cookies`         | Networking       | The cookie draft, with SQLite storage                          | works                        |
| `HTTPCache`       | Networking       | A private HTTP cache (RFC 9111) for Fetch, memory or disk      | groundwork                   |
| `WebSecurity`     | Networking       | CSP, mixed content, HSTS, permissions, structured fields       | groundwork                   |
| `DocumentLoader`  | HTML             | Bytes to a parsed document, with encoding sniffing             | works                        |
| `HTMLParser`      | HTML             | Tokenizer and tree builder                                     | works                        |
| `DOM`             | HTML             | The node tree                                                  | works                        |
| `DocumentParser`  | HTML             | HTML into the DOM, and serialization                           | works                        |
| `HeadlessShell`   | HTML             | Command-line tool printing the DOM of a file or URL            | works                        |
| `CSSParser`       | CSS              | CSS Syntax: tokenizer and parser                               | works                        |
| `Selectors`       | CSS              | Selectors Level 4: parsing, specificity, matching              | works                        |
| `Style`           | CSS              | Cascade and computed values                                    | partial                      |
| `StyleOutput`     | CSS              | The contract from Style to Layout                              | works                        |
| `Typesetting`     | Text             | Fonts, shaping, bidi, line breaking on CoreText                | works                        |
| `Layout`          | Layout and paint | Box tree, block and inline layout, floats                      | partial                      |
| `Paint`           | Layout and paint | Fragment tree to display list                                  | partial                      |
| `DisplayList`     | Layout and paint | The contract from Paint to Raster                              | works                        |
| `Raster`          | Layout and paint | Display list to pixels                                         | works                        |
| `Images`          | Layout and paint | Image sniffing and decoding with ImageIO                       | groundwork                   |
| `RenderPage`      | Layout and paint | Command-line tool: HTML in, PNG out                            | works                        |
| `JSLexer`         | JavaScript       | The lexical grammar                                            | works                        |
| `JSParser`        | JavaScript       | Syntax tree, early errors, scope analysis                      | works                        |
| `JSRegExp`        | JavaScript       | Regular expression parser and matcher                          | works                        |
| `JSNumerics`      | JavaScript       | Numeric conversions                                            | works                        |
| `JSHeap`          | JavaScript       | Values, objects, garbage collector                             | works                        |
| `JSBytecode`      | JavaScript       | Bytecode and compiler                                          | partial                      |
| `JSInterpreter`   | JavaScript       | The interpreter and its built-ins                              | partial                      |
| `JSShell`         | JavaScript       | REPL and script runner                                         | works                        |
| `EventLoop`       | JavaScript       | The HTML event loop                                            | groundwork                   |
| `WebIDL`          | JavaScript       | Web IDL parser and the web platform's IDL                      | groundwork                   |

The app itself is `Apps/Browser`, a thin Xcode project over `BrowserUI` and the engines.

## How the work is organized

- One package per component, so many contributors can work at once without touching the same files. The rules are in [`AGENT.md`](../AGENT.md).
- Contracts first: the plain-data types between stages (`StyleOutput`, the fragment tree, `DisplayList`, the engine protocol) landed early with fixtures, so both sides could be built in parallel.
- Conformance suites define "done": html5lib-tests, test262, web-platform-tests, Unicode's own test files, and others. Each package keeps a ratchet: a list of expected failures that may only shrink.
- Pull requests merge automatically through a merge queue when CI is green. The owner acts as product owner and architect; AI agents wrote most of the code. See the [journal](JOURNAL.md) for how that went.
