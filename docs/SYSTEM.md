# The system

A web browser, a rendering engine, and a JavaScript engine, written in Swift for macOS and iOS/iPadOS on Apple Silicon.

This page is the map; [the drawings](map/README.md) show it as pictures. Each area has its own page with what works, what does not, and why things are the way they are. For the day-by-day story, read the [journal](journal/README.md). For conformance numbers, read [the conformance site](https://oncemoreintotheabyss.github.io/spec/). For the plan and milestones, read [`project/PLAN.md`](../project/PLAN.md).

Every package also has an `AGENT.md` with its contract, its decisions, and its gaps. Those are written for whoever works on the package next; these pages are written for someone who wants to understand the whole.

## Status in one paragraph

The app is a working browser with tabs, windows, history, bookmarks, and settings, and it can show a page with either WebKit or the project's own engine, chosen per tab. The project's own engine loads simple static pages over HTTP and HTTPS, styles them, lays them out, paints them, scrolls, and follows links. It runs a page's classic scripts on the system's JavaScriptCore, behind a protocol the project's own engine will implement too, and they read and change the document while it is parsed, before it is first shown; there are no timers or loading events yet, so what a page does later does not happen. The project's own JavaScript engine runs most of the language and much of the standard library (Promise, Proxy, Date, BigInt, and typed arrays are still missing), and is not connected to pages. See [the app](app.md), [HTML](html.md), [CSS](css.md), [layout and paint](layout-and-paint.md), [text](text.md), [JavaScript](javascript.md), and [networking](networking.md).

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

## How a page's scripts run

```text
LoadedDocument (parsed once, no scripts) ── ExternalScripts: the src of each classic script
 ▼
ScriptFetcher (SwiftEngine): fetch them all, decode
 ▼
parse again: DocumentParser pauses at each </script> ─ PageScriptRunner (PageScripts)
 ▼
ScriptRealm (ScriptEngineInterface) ─ JavaScriptCoreEngine: a JSContext with window, console, and the DOM bindings
 ▼
DocumentHost: the tree being parsed, with selectors and computed style from Style's PageStyle
 ▼
the document as the scripts left it: styled, laid out, and shown, and again when one changes it later
```

## How the project's own JavaScript engine runs (not yet connected to pages)

```text
source ─ JSLexer ─ JSParser (syntax tree and scope analysis, regexes via JSRegExp)
 ▼
JSBytecode: register bytecode
 ▼
JSInterpreter on JSHeap (NaN-boxed values, mark-sweep garbage collector)
```

`EventLoop` models the HTML event loop: it runs the Swift engine's page timers today, and the interpreter and the page will share it. `WebIDL` parses the interface definitions the DOM bindings will be generated from, and is not wired in yet.

## Packages

Every component is its own Swift package under `Packages/`, grouped here by the tracks in [`project/PLAN.md`](../project/PLAN.md). "Depends on" lists only this repo's packages, as the library and executable targets in each `Package.swift` use them (test-only dependencies are left out); 🍁 marks a leaf, a package that depends on none of them. "Spec" says whether the standard behind a package is finite (it can be finished), living but settled (it rarely changes), or never ending (it keeps growing), or whether the package is the project's own design.

Status: **works** means it does its job for the pages and programs tried so far; **partial** means a known large part is missing; **groundwork** means built and tested but not used by anything yet.

### App

| Package               | Depends on                                                                                                                                                                                                                                                                                                        | Spec                          | What it does                                                   | Status  |
| --------------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ----------------------------- | -------------------------------------------------------------- | ------- |
| 🍁 EngineInterface    |                                                                                                                                                                                                                                                                                                                   | ours                          | The protocol every engine implements; the app talks only to it | works   |
| ScriptEngineInterface | DocumentParser, DOM                                                                                                                                                                                                                                                                                               | ours                          | The seam between the rendering engine and a JavaScript engine  | works   |
| 🍁 BrowserData        |                                                                                                                                                                                                                                                                                                                   | ours                          | History, bookmarks, sessions, settings on SQLite               | works   |
| BrowserUI             | BrowserData, EngineInterface                                                                                                                                                                                                                                                                                      | ours                          | Windows, tabs, address bar, menus, settings                    | works   |
| WebKitEngine          | EngineInterface                                                                                                                                                                                                                                                                                                   | ours, wrapping WebKit         | WebKit behind `EngineInterface`                                | works   |
| JavaScriptCoreEngine  | DocumentParser, DOM, Infra, ScriptEngineInterface                                                                                                                                                                                                                                                                 | ours, wrapping JavaScriptCore | JavaScriptCore behind `ScriptEngineInterface`                  | partial |
| SwiftEngine           | Cookies, CSSParser, DisplayList, DocumentLoader, DocumentParser, DOM, EngineInterface, EventLoop, Fetch, FormEncoding, Images, Infra, JavaScriptCoreEngine, JSParser, Layout, MIMESniffing, PageScripts, Paint, Raster, ScriptEngineInterface, Style, StyleOutput, TextEncoding, Typesetting, WebSecurity, WebURL | ours, the glue                | The project's own engine behind `EngineInterface`              | partial |

### Rendering engine

| Package        | Depends on                                                                                                                        | Spec                                    | What it does                                       | Status     |
| -------------- | --------------------------------------------------------------------------------------------------------------------------------- | --------------------------------------- | -------------------------------------------------- | ---------- |
| WebURL         | Infra, ScriptEngineInterface                                                                                                      | WHATWG URL: living, settled             | WHATWG URL parsing                                 | works      |
| TextEncoding   | Infra, ScriptEngineInterface                                                                                                      | WHATWG Encoding: living, settled        | Every WHATWG Encoding decoder and encoder          | works      |
| 🍁 Infra       |                                                                                                                                   | WHATWG Infra: living, settled           | Shared strings, bytes, JSON, base64, namespaces    | works      |
| HTMLParser     | Infra                                                                                                                             | HTML parsing: living, settled           | Tokenizer and tree builder                         | works      |
| DOM            | Infra                                                                                                                             | WHATWG DOM: never ending                | The node tree                                      | works      |
| DocumentParser | DOM, HTMLParser, Infra                                                                                                            | HTML: never ending                      | HTML into the DOM, and serialization               | works      |
| FormEncoding   | Infra, ScriptEngineInterface                                                                                                      | HTML form submission: finite            | Form bodies; urlencoded parser; URLSearchParams    | works      |
| CSSParser      | Infra, TextEncoding                                                                                                               | CSS Syntax 3: living, settled           | CSS Syntax: tokenizer and parser                   | works      |
| Selectors      | CSSParser, Infra                                                                                                                  | Selectors 4 and 5: never ending         | Selector parsing, specificity, matching            | works      |
| 🍁 StyleOutput |                                                                                                                                   | ours, the contract from Style to Layout | The styled tree                                    | works      |
| Style          | CSSParser, DocumentParser, DOM, Infra, Selectors, StyleOutput, Typesetting                                                        | every CSS property: never ending        | Cascade and computed values                        | partial    |
| Typesetting    | DisplayList                                                                                                                       | ours, on CoreText                       | Fonts, shaping, bidi, line breaking                | works      |
| Layout         | DisplayList, StyleOutput, Typesetting                                                                                             | CSS layout modules: never ending        | Box tree, block and inline layout, floats          | partial    |
| 🍁 DisplayList |                                                                                                                                   | ours, the contract from Paint to Raster | Plain-data drawing commands                        | works      |
| Paint          | DisplayList, Layout, StyleOutput, Typesetting                                                                                     | ours, following CSS painting order      | Fragment tree to display list                      | partial    |
| Raster         | DisplayList, Typesetting                                                                                                          | ours, on CoreGraphics                   | Display list to pixels                             | works      |
| Images         | DisplayList, MIMESniffing                                                                                                         | image formats through ImageIO: finite   | Image sniffing and decoding                        | works      |
| 🍁 EventLoop   |                                                                                                                                   | HTML event loop: never ending           | The HTML event loop                                | partial    |
| DocumentLoader | DocumentParser, DOM, Fetch, HTMLParser, Infra, MIMESniffing, TextEncoding, WebURL                                                 | HTML loading: never ending              | Bytes to a parsed document, with encoding sniffing | works      |
| PageScripts    | DocumentParser, DOM, Infra, ScriptEngineInterface                                                                                 | HTML scripting: never ending            | Which `script` elements run, and when              | partial    |
| RenderPage     | CSSParser, DisplayList, DocumentLoader, DOM, Images, Layout, Paint, Raster, Style, StyleOutput, TextEncoding, Typesetting, WebURL | ours, the pipeline                      | Command-line tool: HTML in, PNG out                | works      |
| HTMLElements   | DOM, Infra, TextEncoding, WebURL                                                                                                  | HTML: never ending                      | Element rules over the DOM: hyperlinks, base URL   | groundwork |
| URLPattern     | Infra, JSRegExp, WebURL                                                                                                           | WHATWG URL Pattern: living, settled     | URL patterns: parsing and matching                 | groundwork |

### JavaScript engine

| Package       | Depends on                                                | Spec                                  | What it does                              | Status     |
| ------------- | --------------------------------------------------------- | ------------------------------------- | ----------------------------------------- | ---------- |
| 🍁 JSLexer    |                                                           | ECMAScript: grows yearly, slowly here | The lexical grammar                       | works      |
| 🍁 JSRegExp   |                                                           | ECMAScript: grows yearly              | Regular expression parser and matcher     | works      |
| 🍁 JSNumerics |                                                           | number conversion, BigInt: finite     | Numeric conversions                       | works      |
| JSParser      | Infra, JSLexer, JSRegExp                                  | ECMAScript: grows yearly              | Syntax tree, early errors, scope analysis | works      |
| JSBytecode    | JSParser                                                  | ours                                  | Bytecode and compiler                     | partial    |
| JSHeap        | JSNumerics                                                | ours, shaped by ECMAScript            | Values, objects, garbage collector        | works      |
| JSInterpreter | Infra, JSBytecode, JSHeap, JSNumerics, JSParser, JSRegExp | ECMAScript: grows yearly              | The interpreter and its built-ins         | partial    |
| 🍁 WebIDL     |                                                           | Web IDL: living, small                | Web IDL parser and the web platform's IDL | groundwork |

### Networking

| Package          | Depends on                                                                                             | Spec                                         | What it does                                             | Status  |
| ---------------- | ------------------------------------------------------------------------------------------------------ | -------------------------------------------- | -------------------------------------------------------- | ------- |
| MIMESniffing     | Infra, ScriptEngineInterface                                                                           | WHATWG MIME Sniffing: living, settled        | MIME types and the MIME Sniffing standard                | works   |
| Cookies          | Infra, ScriptEngineInterface, WebURL                                                                   | RFC 6265bis: finite                          | The cookie draft, with SQLite storage                    | works   |
| WebSecurity      | Infra, JSNumerics, WebURL                                                                              | CSP grows; mixed content and HSTS are finite | CSP, mixed content, HSTS, permissions, structured fields | works   |
| Fetch            | Cookies, DOM, HPACK, Infra, MIMESniffing, QPACK, ScriptEngineInterface, WebSecurity, WebURL, Zstandard | WHATWG Fetch: never ending; HTTP/1.1: finite | Requests, responses, redirects, its own HTTP/1.1         | partial |
| HTTPCache        | Fetch, FormEncoding, WebSecurity, WebURL                                                               | RFC 9111: finite                             | A private HTTP cache for Fetch, memory or disk           | works   |
| ProxyCredentials | Fetch                                                                                                  | ours                                         | Proxy passwords: the Keychain, then a sign-in            | partial |
| 🍁 HPACK         |                                                                                                        | RFC 7541: finite                             | HTTP/2 header compression                                | works   |
| QPACK            | HPACK                                                                                                  | RFC 9204: finite                             | HTTP/3 field compression                                 | works   |
| 🍁 Zstandard     |                                                                                                        | RFC 8878: finite                             | Zstandard decoding, on Meta's libzstd                    | works   |

### Tooling

| Package              | Depends on                                                                 | Spec | What it does                                          | Status |
| -------------------- | -------------------------------------------------------------------------- | ---- | ----------------------------------------------------- | ------ |
| HeadlessShell        | DocumentLoader, DocumentParser, DOM, Infra, TextEncoding, WebURL           | ours | Command-line tool printing the DOM of a file or URL   | works  |
| JSShell              | JSHeap, JSInterpreter                                                      | ours | REPL and script runner                                | works  |
| JSONBenchmark        | Infra, JSHeap, JSInterpreter, JSNumerics                                   | ours | Times JSON parsers and serializers against each other | works  |
| WPTSubtests          | ConformanceRunner, HTMLParser                                              | ours | Counts a web-platform-tests file's subtests           | works  |
| 🍁 ConformanceRunner |                                                                            | ours | Outcomes, suite adapters, and the conformance ratchet | works  |
| WPTTestharness       | ConformanceRunner, DocumentParser, DOM, PageScripts, ScriptEngineInterface | ours | Runs a web-platform-tests testharness.js page         | works  |

The app itself is `Apps/Browser`, a thin Xcode project over `BrowserUI` and the engines.

## How the work is organized

- One package per component, so many contributors can work at once without touching the same files. The rules are in [`AGENT.md`](../AGENT.md).
- Contracts first: the plain-data types between stages (`StyleOutput`, the fragment tree, `DisplayList`, the engine protocol) landed early with fixtures, so both sides could be built in parallel.
- Conformance suites define "done": html5lib-tests, test262, web-platform-tests, Unicode's own test files, and others. Each package keeps a ratchet: a list of expected failures that may only shrink.
- Pull requests merge automatically when CI is green. The owner acts as product owner and architect; AI agents wrote most of the code. See the [journal](journal/README.md) for how that went.

## Dependency graph

Each package nests the packages it depends on. The ones at the top level are what nothing else in `Packages/` depends on. A package is spelled out in full the first time it appears; after that it is just its name followed by ↑. 🍁 marks a leaf, as in the tables above.

- BrowserUI
   - 🍁 BrowserData
   - 🍁 EngineInterface
- HeadlessShell
   - DocumentLoader
      - DocumentParser
         - DOM
            - 🍁 Infra
         - HTMLParser
            - 🍁 Infra
         - 🍁 Infra
      - DOM ↑
      - Fetch
         - Cookies
            - 🍁 Infra
            - ScriptEngineInterface
               - DocumentParser ↑
               - DOM ↑
            - WebURL
               - 🍁 Infra
               - ScriptEngineInterface ↑
         - DOM ↑
         - 🍁 HPACK
         - 🍁 Infra
         - MIMESniffing
            - 🍁 Infra
            - ScriptEngineInterface ↑
         - QPACK
            - 🍁 HPACK
         - ScriptEngineInterface ↑
         - WebSecurity
            - 🍁 Infra
            - 🍁 JSNumerics
            - WebURL ↑
         - WebURL ↑
         - 🍁 Zstandard
      - HTMLParser ↑
      - 🍁 Infra
      - MIMESniffing ↑
      - TextEncoding
         - 🍁 Infra
         - ScriptEngineInterface ↑
      - WebURL ↑
   - DocumentParser ↑
   - DOM ↑
   - 🍁 Infra
   - TextEncoding ↑
   - WebURL ↑
- HTMLElements
   - DOM ↑
   - 🍁 Infra
   - TextEncoding ↑
   - WebURL ↑
- HTTPCache
   - Fetch ↑
   - FormEncoding
      - 🍁 Infra
      - ScriptEngineInterface ↑
   - WebSecurity ↑
   - WebURL ↑
- JSONBenchmark
   - 🍁 Infra
   - JSHeap
      - 🍁 JSNumerics
   - JSInterpreter
      - 🍁 Infra
      - JSBytecode
         - JSParser
            - 🍁 Infra
            - 🍁 JSLexer
            - 🍁 JSRegExp
      - JSHeap ↑
      - 🍁 JSNumerics
      - JSParser ↑
      - 🍁 JSRegExp
   - 🍁 JSNumerics
- JSShell
   - JSHeap ↑
   - JSInterpreter ↑
- ProxyCredentials
   - Fetch ↑
- RenderPage
   - CSSParser
      - 🍁 Infra
      - TextEncoding ↑
   - 🍁 DisplayList
   - DocumentLoader ↑
   - DOM ↑
   - Images
      - 🍁 DisplayList
      - MIMESniffing ↑
   - Layout
      - 🍁 DisplayList
      - 🍁 StyleOutput
      - Typesetting
         - 🍁 DisplayList
   - Paint
      - 🍁 DisplayList
      - Layout ↑
      - 🍁 StyleOutput
      - Typesetting ↑
   - Raster
      - 🍁 DisplayList
      - Typesetting ↑
   - Style
      - CSSParser ↑
      - DocumentParser ↑
      - DOM ↑
      - 🍁 Infra
      - Selectors
         - CSSParser ↑
         - 🍁 Infra
      - 🍁 StyleOutput
      - Typesetting ↑
   - 🍁 StyleOutput
   - TextEncoding ↑
   - Typesetting ↑
   - WebURL ↑
- SwiftEngine
   - Cookies ↑
   - CSSParser ↑
   - 🍁 DisplayList
   - DocumentLoader ↑
   - DocumentParser ↑
   - DOM ↑
   - 🍁 EngineInterface
   - 🍁 EventLoop
   - Fetch ↑
   - FormEncoding ↑
   - Images ↑
   - 🍁 Infra
   - JavaScriptCoreEngine
      - DocumentParser ↑
      - DOM ↑
      - 🍁 Infra
      - ScriptEngineInterface ↑
   - JSParser ↑
   - Layout ↑
   - MIMESniffing ↑
   - PageScripts
      - DocumentParser ↑
      - DOM ↑
      - 🍁 Infra
      - ScriptEngineInterface ↑
   - Paint ↑
   - Raster ↑
   - ScriptEngineInterface ↑
   - Style ↑
   - 🍁 StyleOutput
   - TextEncoding ↑
   - Typesetting ↑
   - WebSecurity ↑
   - WebURL ↑
- URLPattern
   - 🍁 Infra
   - 🍁 JSRegExp
   - WebURL ↑
- 🍁 WebIDL
- WebKitEngine
   - 🍁 EngineInterface
- WPTSubtests
   - 🍁 ConformanceRunner
   - HTMLParser ↑
- WPTTestharness
   - 🍁 ConformanceRunner
   - DocumentParser ↑
   - DOM ↑
   - PageScripts ↑
   - ScriptEngineInterface ↑
