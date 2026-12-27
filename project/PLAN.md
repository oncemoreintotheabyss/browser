# Plan

Status: 2026-12-23.

Names are descriptive placeholders, not final names.

## Goals

- A browser for macOS, iOS, and iPadOS, written in Swift, with its own rendering engine and its own JavaScript engine.
- Both engines usable by other apps, the way WebKit and JavaScriptCore are (see _Two embeddable engines_).
- Conformance to the web's own specs and test suites as the definition of what "works" (see _Specs and tests_).

## Principles

- Small moves. Every step ends in something runnable or testable.
- Built to be worked on by many contributors at once. Parallelism is a design constraint, not a nice-to-have (see _Repo layout and parallel work_).
- Each component is its own Swift package in its own folder of one shared repo, with its own `Package.swift`, `script/` folder, tests, and `CHANGELOG`.
- Components talk through small, plain-data interfaces so that they can be built and tested alone.
- Contract first: the interface types and fixtures between two components land before either side is built, so that both sides can start at once.
- Conformance suites are the spec for what's "done".
- WebKit is the bootstrap engine and the reference implementation (render the same page in both, diff the output).
- Lean on Apple-provided frameworks for everything that is not the engine itself: `CoreText`, `CoreGraphics`, `Metal`, `ImageIO`, `Network`, `Security`, `Compression`, `AVFoundation`, `SQLite`, ...
- Swift 6 strict concurrency from day one. Swift Testing. SwiftUI only.
- Interpreter before JIT. Correct before fast. Single process before multi-process.
- Every pixel of app UI must fight for and earn its place on screen, and keep proving its value to stay there.

## Repo layout and parallel work

One git repo, one folder per component.
Git conflicts come from two branches editing the same file,
not from sharing a repo, so the layout is designed to leave almost no shared files.

```txt
browser/                  github.com/oncemoreintotheabyss/browser (public)
  AGENT.md, STYLE.md      rules for everyone working here
  project/PLAN.md         this file
  docs/                   the system explained for people: a map, a page per area, a journal
  Apps/Browser/           Xcode project: thin shell, logic lives in packages
  Packages/
    JSInterpreter/
    Style/
    WebURL/               Package.swift, Sources/, Tests/, script/, AGENT.md, decisions/, changelog/
    ...
  script/                 repo-wide: runs each package's scripts
```

### Rules that keep contributors out of each other's way

- **One task, one package, one worktree, one PR.** Each contributor works in its own git worktree on its own branch and changes one package folder.
- **No shared hot files.** No root `Package.swift` listing every package, no central registry file that every new feature has to edit. Changelog entries, decisions, and journal posts are one file each.
- **Shared files change in their own PRs.** CI config, the package template, lint config: rare, small, and never bundled with feature work.
- **Interface changes go first and alone.** A change to a contract between packages is its own PR, updating both sides and the fixtures. Being in one repo makes this a single atomic change.
- **Small PRs, merged fast.** Short-lived branches are the main defense against conflicts.
- **Contributors merge on their own.** A PR merges automatically once CI and the laptop's `local-ci` run are green: tests, lint, format, and there’s no drop in a conformance spec suite success totals. The project owner’s role is product designer and system architect: sets direction, owns contracts and the plan, reviews demos.
- **Checks are path-filtered.** A PR changing one package runs test for that package and its dependents only.
- **Tasks are claimed before they are started** (GitHub issues, one per task) so two contributors never pick up the same work.
- **Conformance suites are fetched, not committed** (see _Specs and tests_).
- **The app’s Xcode project uses folder-synchronized groups**, so adding a file does not edit the project file.

### Parallelism inside a package

Folders stop conflicts between components. Inside a big component, work is split so that tasks map to separate files:

- One file per spec unit: per tokenizer state group, CSS property, layout mode, JS builtin, bytecode instruction family, etc.
- Expected-failure lists are one file per upstream test file, not one giant list.
- Registration points (a table of all CSS properties, all builtins, etc) are the remaining hot spots. Keep them one line per entry, alphabetized, so concurrent additions merge cleanly.

### Where the real blocking is

Not git. Dependency chains: Layout wants Style's output, Style wants Selectors, and so on. The fix is to create a contract first. Land the output types of each stage (parsed stylesheet, computed style, layout tree, display list, etc) early on with hand-written fixtures. Then build downstream against the fixtures while upstream is still being written.

### When to split a package into its own repo

When it is stable and useful outside this project (WebURL, TextEncoding, HTMLParser, either engine as a whole). Not before.

## The seams

### Whole engines, per tab

The app never imports WebKit or our engine directly. It imports one package that defines the engine protocol. Each engine is an adapter package conforming to it.

```txt
                |                 | <── WebKitEngine (wraps WebKit's SwiftUI WebView/WebPage)
Browser app ──> | EngineInterface |
                |                 | <── SwiftEngine  (wraps our engine)
```

The interface covers a SwiftUI view for the page, navigation commands, and observable state (URL, title, loading, progress, back/forward, favicon), and grows only as the app needs it. Engine choice is per tab and is switchable at runtime. This means that side-by-side comparison is a feature of the app, not just part of a test rig.

### Renderer and JavaScript engine, independently

The renderer and the JavaScript engine must be swappable independently. Any of these combinations should be a configuration, not a rewrite:

| Renderer     | JavaScript engine     | Why it matters                                                      |
| ------------ | --------------------- | ------------------------------------------------------------------- |
| WebKit       | JavaScriptCore        | What ships on iOS under today’s rules                               |
| Our renderer | JavaScriptCore        | Our renderer runs real pages before our JavaScript engine is ready  |
| Our renderer | Our JavaScript engine | The goal                                                            |
| WebKit       | Our JavaScript engine | Not possible through WebKit’s API. Listed here so nobody assumes it |

So, the renderer reaches script only through `ScriptEngineInterface`. `JavaScriptCore` implements today (`JavaScriptCoreEngine`) and our engine will implement next. Nothing in the renderer may import our JavaScript engine’s packages directly.

## Two embeddable engines

The end state is two frameworks other apps can use, as they use `WebKit` and `JavaScriptCore` today. Their names are not chosen.

| Framework             | Like           | What an app gets                                                               |
| --------------------- | -------------- | ------------------------------------------------------------------------------ |
| The rendering engine  | WebKit         | A SwiftUI view and a page model: load, navigate, observe, script the page      |
| The JavaScript engine | JavaScriptCore | Contexts, values, calling into and out of JavaScript, with no browser in sight |

What that means now, while both are still growing:

- **The browser is the first embedder, not a special one.** It reaches each engine only through the API another app would use: `EngineInterface` for the renderer, the embedding API for the JavaScript engine.
- **The JavaScript engine depends on nothing from the browser**: no DOM, no style, no layout. `JSShell` runs it alone. The browser reaches it through generated bindings.
- **No choices that make freezing an API hard later:** no browser or app types in a public API, no assumption that an engine is the only one in the process, no global state, and nothing that rules out a JIT where a platform allows one.
- **Each API grows from what its first embedder needs, then freezes.** Once settled, each engine moves to its own repository and the browser depends on it like any other app would.

## Components

Each track lists its packages, then its milestones. A milestone is a demo, not a layer, and its number is the GitHub milestone its issues carry.

Status indicators:

- ✅ done
- ⚠️ in progress
- ❌ not started

For how far along each spec is, see [the conformance site](https://oncemoreintotheabyss.github.io/spec/)
This file has ✅⚠️❌ statuses, not spec conformance numbers.

### A: App

| Package                    | Does                                                                     |     |
| -------------------------- | ------------------------------------------------------------------------ | --- |
| EngineInterface            | The engine protocol and shared value types                               | ✅  |
| WebKitEngine               | WebKit behind EngineInterface                                            | ✅  |
| BrowserUI + `Apps/Browser` | The app: windows, tabs, address bar, navigation (macOS, iOS not started) | ⚠️  |
| BrowserData                | History, bookmarks, session restore, settings                            | ⚠️  |
| ProxyCredentials           | Answering a proxy's sign-in                                              | ✅  |
| SwiftEngine                | Our engine behind EngineInterface                                        | ⚠️  |
| ArticleExtraction          | A page's HTML in, its article out                                        | ✅  |
| ReaderMode                 | An article as a page of its own                                          | ✅  |
| HTMLToMarkdown             | HTML as Markdown, for the article files Archive keeps                    | ❌  |

| #   | Milestone                               | Demo                                                     |     |
| --- | --------------------------------------- | -------------------------------------------------------- | --- |
| A-0 | Repo, package template, scripts         | `script/test` is green on an empty package               | ✅  |
| A-1 | EngineInterface + WebKitEngine          | One window, one hardcoded URL, rendered via the protocol | ✅  |
| A-2 | Address bar, back/forward/reload        | Usable single-tab browser on macOS                       | ✅  |
| A-3 | iOS/iPadOS target                       | Same app on a phone and tablet                           | ❌  |
| A-4 | Tabs and windows                        | Daily-driver shape                                       | ⚠️  |
| A-5 | History, bookmarks, session restore     | Survives a relaunch                                      | ⚠️  |
| A-6 | Second engine slot                      | A stub engine that renders "hello" proves the swap works | ✅  |
| A-7 | Downloads, find in page, zoom, settings | Fills in as needed                                       | ⚠️  |

### E: Rendering engine

| Package          | Does                                                                                  |     |
| ---------------- | ------------------------------------------------------------------------------------- | --- |
| Infra            | WHATWG Infra standard, shared by many packages: code points, strings, JSON, base64    | ✅  |
| WebURL           | WHATWG URL parsing and serialization, IDNA                                            | ✅  |
| URLPattern       | The URL Pattern standard                                                              | ✅  |
| TextEncoding     | WHATWG Encoding: decoding and encoding every legacy encoding                          | ✅  |
| FormEncoding     | `application/x-www-form-urlencoded`, `URLSearchParams`                                | ✅  |
| HTMLParser       | HTML tokenizer                                                                        | ✅  |
| DocumentParser   | HTML tree builder into the DOM                                                        | ✅  |
| DocumentDecoding | Bytes and `Content-Type` to document: MIME type, encoding sniffing, decoding, parsing | ❌  |
| DocumentLoader   | Loading a document: fetching it, its origin and parent; DocumentDecoding makes it     | ⚠️  |
| DOM              | Node tree, mutation, events, ranges                                                   | ⚠️  |
| HTMLElements     | Element-specific behavior: links, forms, iframes, and the rest                        | ⚠️  |
| CSSParser        | CSS Syntax: tokenizer, rules, declarations, values                                    | ⚠️  |
| Selectors        | Selector parsing, matching, specificity                                               | ⚠️  |
| Style            | Cascade, inheritance, computed values, custom properties, media queries               | ⚠️  |
| StyleOutput      | Contract: computed style and the styled tree                                          | ✅  |
| Layout           | Box tree, then block, inline, flex, grid, table, positioned, floats                   | ⚠️  |
| Typesetting      | Text: font matching, shaping on CoreText, bidi, line breaking                         | ⚠️  |
| Paint            | Display list from the layout tree: painting order, stacking contexts                  | ⚠️  |
| DisplayList      | Contract: drawing commands as plain data                                              | ✅  |
| Raster           | Display list to pixels on CoreGraphics (Metal later)                                  | ⚠️  |
| Images           | Image sniffing and decoding through ImageIO                                           | ⚠️  |
| EventLoop        | HTML event loop, task queues, microtasks, timers                                      | ⚠️  |
| PageScripts      | Which `script` elements run, when, and in which realm                                 | ⚠️  |
| Compositor       | Layers, scrolling, animations, hit testing                                            | ❌  |
| SVG              | SVG parsing and rendering                                                             | ❌  |
| Accessibility    | Accessibility tree exposed through SwiftUI accessibility                              | ❌  |
| Media            | `<audio>` and `<video>` on AVFoundation                                               | ❌  |
| Canvas           | 2D canvas on CoreGraphics (WebGL and WebGPU later)                                    | ❌  |
| MathML           | MathML Core layout and rendering                                                      | ❌  |

| #    | Milestone                                              | Demo                                           |     |
| ---- | ------------------------------------------------------ | ---------------------------------------------- | --- |
| E-0  | HTML tokenizer                                         | `html5lib` tokenizer tests passing             | ✅  |
| E-1  | Tree builder + minimal DOM                             | CLI prints a DOM tree for an HTML file         | ✅  |
| E-2  | CSS parser                                             | CLI prints parsed stylesheets                  | ✅  |
| E-3  | Selectors + cascade                                    | CLI prints computed styles per element         | ✅  |
| E-4  | Block layout with text                                 | CLI writes a PNG of a text-only page           | ✅  |
| E-5  | SwiftEngine adapter                                    | That page shows up in a browser tab            | ✅  |
| E-6  | Fetch + links                                          | Click from page to page on simple static sites | ✅  |
| E-7  | Inline layout, images, colors, borders, backgrounds    | Simple real-world pages are recognizable       | ⚠️  |
| E-8  | Scrolling, hit testing, text selection                 | Feels like a page, not a picture               | ⚠️  |
| E-9  | Forms and input                                        | Submit a search form                           | ⚠️  |
| E-10 | Flexbox                                                | Flexbox reftests pass                          | ⚠️  |
| E-11 | Positioned layout, floats, tables                      | Acid1 renders correctly                        | ⚠️  |
| E-12 | Grid                                                   | Grid reftests pass                             | ⚠️  |
| E-13 | Scripts via JavaScriptCore + first bindings            | DOM-manipulating pages work                    | ⚠️  |
| E-14 | Metal raster, compositor, animations                   | Smooth scrolling                               | ❌  |
| E-15 | MathML                                                 | Fractions, roots, and scripts render in a page | ❌  |
| E-16 | SVG                                                    | SVG images and inline SVG render               | ❌  |
| E-17 | Canvas                                                 | A 2D canvas drawing renders                    | ❌  |
| E-18 | Media                                                  | A `<video>` plays in a page                    | ❌  |
| E-19 | Accessibility                                          | VoiceOver reads a page                         | ❌  |
| E-20 | Onward: shadow trees, writing modes, filters, and more |                                                | ⚠️  |

### J: JavaScript engine

| Package               | Does                                                             |     |
| --------------------- | ---------------------------------------------------------------- | --- |
| JSLexer               | Tokens, including regex and template literal contexts            | ✅  |
| JSParser              | Syntax tree, early errors, scope analysis                        | ✅  |
| JSBytecode            | Compiler from syntax tree to bytecode                            | ⚠️  |
| JSInterpreter         | Bytecode VM, realms, built-ins, modules, Temporal                | ⚠️  |
| JSHeap                | Values, object model, garbage collector                          | ⚠️  |
| JSNumerics            | Number to string, string to number, BigInt                       | ✅  |
| JSRegExp              | Regex compiler and matcher                                       | ⚠️  |
| JSShell               | The engine alone on the command line                             | ✅  |
| WebIDL                | IDL parser (done), binding generator                             | ⚠️  |
| ScriptEngineInterface | The seam between the renderer and any JavaScript engine          | ✅  |
| JavaScriptCoreEngine  | JavaScriptCore behind the seam, until our engine takes its place | ✅  |
| Intl                  | ECMA-402 (see Unicode for where its data comes from)             | ❌  |
| WebAssembly           | Later                                                            | ❌  |
| JIT                   | Later, platform restrictions on iOS (see _Risks_)                | ❌  |

| #    | Milestone                                | Demo                                                    |     |
| ---- | ---------------------------------------- | ------------------------------------------------------- | --- |
| J-0  | Lexer                                    | Tokenizes test262 sources                               | ✅  |
| J-1  | Parser                                   | test262 parse tests passing                             | ✅  |
| J-2  | Bytecode + interpreter core              | CLI REPL: arithmetic, variables, functions, closures    | ✅  |
| J-3  | Object model + GC                        | Objects, prototypes, arrays, survives allocation stress | ⚠️  |
| J-4  | Core builtins                            | test262 built-ins climbing, tracked per commit          | ⚠️  |
| J-5  | Exceptions, iterators, generators, async |                                                         | ⚠️  |
| J-6  | RegExp                                   |                                                         | ⚠️  |
| J-7  | Modules                                  |                                                         | ⚠️  |
| J-8  | Embedding API + WebIDL bindings          | Replaces JavaScriptCore in SwiftEngine                  | ⚠️  |
| J-9  | Intl                                     | test262 `intl402` runs and climbs                       | ❌  |
| J-10 | Temporal                                 | test262 Temporal built-ins pass                         | ✅  |
| J-11 | Performance                              | JetStream runs, its score is tracked per commit         | ❌  |
| J-12 | WebAssembly                              | The WebAssembly spec tests run and climb                | ❌  |
| J-13 | JIT                                      | Hot functions compile where the platform allows         | ❌  |

### N: Networking

| Package      | Does                                                                                   |     |
| ------------ | -------------------------------------------------------------------------------------- | --- |
| Fetch        | Fetch standard on its own HTTP/1.1 and HTTP/2 over `Network.framework`, `XHR`, streams | ⚠️  |
| HTTPCache    | HTTP caching semantics                                                                 | ✅  |
| Cookies      | Cookie parsing, storage, partitioning                                                  | ⚠️  |
| WebSecurity  | Origins, CSP, mixed content, HSTS, permissions policy, sandbox flags                   | ⚠️  |
| MIMESniffing | MIME types and the MIME Sniffing standard                                              | ✅  |
| HPACK        | HTTP/2 header compression                                                              | ✅  |
| QPACK        | HTTP/3 header compression                                                              | ✅  |
| Zstandard    | `Content-Encoding: zstd`, on Meta's reference decoder                                  | ✅  |

| #   | Milestone                     | Demo                                                                                              |     |
| --- | ----------------------------- | ------------------------------------------------------------------------------------------------- | --- |
| N-0 | Fetch, MIME sniffing, cookies | Simple static sites load over HTTP/1.1, with cookies                                              | ✅  |
| N-1 | Real-world loading            | Compressed and streamed responses and connection reuse: everyday sites load correctly and quickly | ⚠️  |
| N-2 | HTTP/2                        | Pages from HTTP/2-only servers load, many requests share one connection                           | ✅  |
| N-3 | HTTP cache                    | Revisits are served from cache, with correct revalidation                                         | ✅  |
| N-4 | Web security                  | CSP, mixed content, and HSTS are enforced on loads                                                | ⚠️  |
| N-5 | HTTP/3                        | Over QUIC, when a server offers it                                                                | ⚠️  |

### P: Platform services

| Package   | Does                                                               |     |
| --------- | ------------------------------------------------------------------ | --- |
| Storage   | localStorage, sessionStorage, IndexedDB, Cache API on SQLite       | ❌  |
| Processes | Multi-process split and sandboxing (XPC on macOS, iOS options TBD) | ❌  |
| Workers   | Web workers, service workers                                       | ❌  |

| #   | Milestone | Demo                                                                |     |
| --- | --------- | ------------------------------------------------------------------- | --- |
| P-1 | Storage   | `localStorage` and IndexedDB persist across launches                | ❌  |
| P-2 | Processes | Each site's content runs in its own sandboxed process (macOS first) | ❌  |
| P-3 | Workers   | Web workers and service workers run scripts off the page            | ❌  |

### T: Tooling

| Package           | Does                                                                        |     |
| ----------------- | --------------------------------------------------------------------------- | --- |
| `script/generate` | The package template: scripts, lint and format config                       | ✅  |
| ConformanceRunner | Runs every suite under one ratchet and writes the results the site shows    | ✅  |
| WPTTestharness    | Runs a testharness.js page on our parser, DOM, and style                    | ⚠️  |
| WPTSubtests       | Counts a WPT file's subtests, so files not yet run still count in the total | ✅  |
| HeadlessShell     | CLI: a file or URL in, a DOM dump out                                       | ✅  |
| RenderPage        | CLI: a page in, a PNG out, runs the CSS reftests                            | ⚠️  |
| JSONBenchmark     | Times our JSON against Foundation's and JavaScriptCore's                    | ✅  |
| VisualDiff        | Renders a page in WebKitEngine and SwiftEngine, diffs the images            | ❌  |
| DevTools          | Inspector, console, network panel                                           | ❌  |

| #   | Milestone                          | Demo                                                                                                                       |     |
| --- | ---------------------------------- | -------------------------------------------------------------------------------------------------------------------------- | --- |
| T-1 | Conformance site, whole suites     | Every spec's row counts its whole upstream suite and drills down to each test by name, with its status and reason          | ⚠️  |
| T-2 | Spec standing                      | Each row and test shows its standing (standard, draft, proposal, tentative) and our support decision                       | ⚠️  |
| T-3 | Trustworthy CI                     | A green pull request means green: local-ci and the backstop catch every break, with no flaky tests and no compiler warnings | ⚠️  |
| T-4 | Every testharness page runs        | WPTTestharness and WPTSubtests run or count every testharness page, `.sub.` and `.xhtml` included, on either engine         | ⚠️  |
| T-5 | VisualDiff                         | A page renders in WebKitEngine and SwiftEngine side by side, with the pixel diff                                           | ❌  |
| T-6 | DevTools                           | An inspector, console, and network panel on a live page                                                                    | ❌  |

## Dependency shape

```txt
Contracts first:
  EngineInterface, StyleOutput, DisplayList, ScriptEngineInterface

Pipeline, bytes to pixels:
  Fetch ─> DocumentLoader ─> DocumentDecoding ─> HTMLParser ─> DocumentParser ─> DOM
  CSSParser ─> Selectors ─> Style ─> Layout (+ Typesetting) ─> Paint ─> Raster

Script:
  JSLexer ─> JSParser ─> JSBytecode ─> JSInterpreter (+ JSHeap, JSRegExp, JSNumerics)
  PageScripts + EventLoop ─> ScriptEngineInterface <── JavaScriptCoreEngine, later our engine

Joins:
  SwiftEngine   ties the pipeline to the app
  Bindings      tie the JavaScript engine to the DOM (WebIDL's generator, J-8)
```

## Specs and tests

### How a suite is used

- **Fetched, never committed.** Each package's `script/bootstrap` pins a suite to a commit and fetches it into a cache shared by every worktree.
- **One ratchet per package**, on `ConformanceRunner`: every upstream file has an expected-failure list, and a test fails on an unexpected failure and on an unexpected pass, so a pass count can only go up.
- **Three lists for a test that does not pass:** expected failures (we are wrong or incomplete), upstream errata (upstream's test is wrong, with evidence), or support decisions (we chose not to support it).
- **The whole suite counts.** A row covers a spec's whole suite, and a test not run yet is a skip with its reason, so a percentage cannot rise by leaving tests out.
- **Results are committed** per package and published on [the conformance site](https://oncemoreintotheabyss.github.io/spec/), grouped by area and spec.
- **WPT pages run on our own engine** (parser, DOM, selectors, style), with only the page's JavaScript borrowed from JavaScriptCore until our JavaScript engine implements `ScriptEngineInterface`. A failure is ours.

### Upstream suites in use

| Suite                                  | Covers                                                                                      |
| -------------------------------------- | ------------------------------------------------------------------------------------------- |
| web-platform-tests (WPT)               | URL, Encoding, HTML parsing, CSS, Fetch, XHR, streams, cookies, security, FileAPI, and more |
| test262                                | The JavaScript language, built-ins, Annex B, Intl, staging                                  |
| html5lib-tests                         | HTML tokenizer, tree construction, encoding sniffing                                        |
| css-parsing-tests, css-tokenizer-tests | CSS Syntax                                                                                  |
| Unicode Character Database test files  | Bidi and line breaking (from our mirror, `oncemoreintotheabyss/ucd`)                        |
| JSONTestSuite, nativejson-benchmark    | JSON parsing                                                                                |
| webidl2.js tests                       | Web IDL parsing                                                                             |
| WebAssembly spec tests                 | WebAssembly (counted, not run yet)                                                          |
| cache-tests                            | HTTP caching                                                                                |
| http-state, publicsuffix-list tests    | Cookies                                                                                     |
| hpack-test-case, qifs                  | HTTP/2 and HTTP/3 header compression                                                        |
| structured-field-tests                 | HTTP structured fields                                                                      |

### Home-grown

- **Infra's suite.** The Infra standard has no upstream suite, so the package has its own, reported on the site as home-grown.
- **Package tests on real fixture files** in each package's `Tests/Fixtures/`, for whatever isn't covered by an upstream suite.
- **Our own tooling around upstream suites:** `WPTTestharness` to run WPT pages, `WPTSubtests` to count them, `RenderPage` to run reftests.

### Not used yet

| Suite or test                      | When                                                            |
| ---------------------------------- | --------------------------------------------------------------- |
| Acid1, Acid2, Acid3                | Demo milestones: Acid1 at E-11, Acid2 after the rest of CSS 2.1 |
| unicode-org text-rendering-tests   | With Typesetting's shaping, mostly `CoreText`'s job             |
| Khronos WebGL suite, WebGPU CTS    | With Canvas                                                     |
| PngSuite                           | With Images, mostly `ImageIO`'s job                             |
| W3C SVG 1.1 suite, resvg's tests   | With SVG                                                        |
| h2spec                             | With Fetch's HTTP/2                                             |
| Speedometer, JetStream, MotionMark | Performance, once things work                                   |

## Unicode

| Need                                                       | Where it comes from                                                                                                                                               |
| ---------------------------------------------------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Strings inside the engine                                  | Swift `String` and `Unicode.Scalar`: the HTML parser works on an array of scalars, and lone surrogates come in only through its UTF-16 entry                      |
| JavaScript strings                                         | UTF-16 code units, as the language requires                                                                                                                       |
| Decoding bytes to text                                     | `TextEncoding`, our own: the SDK's ICU module has no converter API                                                                                                |
| Bidi (UAX #9) and line breaking (UAX #14)                  | Our own algorithms in `Typesetting`, held to the UCD's own test files with character properties from the system's ICU                                             |
| Shaping and font metrics                                   | `CoreText`                                                                                                                                                        |
| IDNA                                                       | The system's ICU                                                                                                                                                  |
| Identifiers in JavaScript (`ID_Start`, `ID_Continue`)      | The Swift standard library                                                                                                                                        |
| RegExp property escapes and case folding                   | Tables generated from the UCD, bundled with `JSRegExp`                                                                                                            |
| Normalization and case mapping in JavaScript               | Foundation                                                                                                                                                        |
| Intl (collation, number and date formatting, segmentation) | Not started. The SDK's ICU module exposes only `uchar`, `uidna`, `uregex`, `ustring`, `utext`, and `utf*`, so this data has to come from Foundation or be bundled |

The Unicode version is not one number today: the system's ICU, the Swift standard library, and the bundled UCD tables (17.0.0) can each be different versions, which means that a test's result can depend on the machine running it.
The ratchets that depend on it say so and allow for it.

## Maybe: things in and around a browser

An unordered collection of web and internet related things that may or may not make sense in or around a browser.
Nothing here is committed to, scheduled, or blocking.
Each would be its own package, so any of them can be picked up independently, and most are useful outside the browser too.

| Idea                               | What it could be                                                     | Leans on                                  |
| ---------------------------------- | -------------------------------------------------------------------- | ----------------------------------------- |
| RSS/Atom                           | Feed parsing, discovery from a page, a built-in feed reader          | XML parsing, Fetch                        |
| Podcasts                           | Podcast feeds on top of RSS/Atom: subscriptions, playback, downloads | RSS/Atom, Media                           |
| PDF viewer                         | Viewing PDFs in a tab                                                | PDFKit to start, our own later, on Raster |
| LaTeX to HTML/PDF                  | Rendering LaTeX documents or fragments                               | MathML, HTML to PDF                       |
| Markdown to HTML                   | Rendering `.md` files and URLs as pages                              | HTMLParser output types                   |
| HTML to PDF                        | Print and save-as-PDF, paged layout                                  | Layout (pagination), Paint                |
| Built-in ad blocker                | Blocking requests and hiding elements from filter lists              | Fetch, Selectors                          |
| Tracker and cookie-banner blocking | Same machinery as the ad blocker, different lists                    | Ad blocker, Cookies                       |
| Page archiving                     | Saving a page as a single self-contained file                        | Fetch, DocumentLoader                     |
| Translation                        | Translating a page in place                                          | Apple's Translation framework             |
| Text to speech                     | Reading a page or reader-mode article aloud                          | Reader mode, AVFoundation                 |
| JSON, XML, and plain-text viewers  | Readable rendering of non-HTML responses                             | DocumentDecoding                          |

### Optional features, built in or as extensions

Further ideas, each a candidate for an optional built-in feature or an extension on the system above. Very experimental, to keep or strike:

| Idea                         | What it could be                                                                                                                                                                                                                                                                                                                                            | Leans on                                                    |
| ---------------------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ----------------------------------------------------------- |
| Features built as extensions | An extension system the browser's own optional features are built on (ad blocker, reader mode, feed reader), so they prove the API and can be removed or replaced                                                                                                                                                                                           | WebExtensions-style API, the JavaScript engine, WebSecurity |
| A player for every format    | An audio and video player for far more than AVFoundation plays, closer to VLC: a small built-in player plus format extensions. Opening a file or stream the browser cannot play offers to install the extension for it in one click, the way a code editor offers the extension for a language it does not know yet. See "Media formats and licenses" below | Media, AVFoundation, the extension system                   |
| Native media players         | Replace the audio and video players on sites such as YouTube, Vimeo, Bandcamp, and Spotify with simpler native ones                                                                                                                                                                                                                                         | Media, AVFoundation, the extension system                   |
| User styles and user scripts | Per-site CSS and JavaScript supplied by the user                                                                                                                                                                                                                                                                                                            | Style, the JavaScript engine                                |
| Gemini and Gopher            | Other small-internet protocols behind the same tab UI                                                                                                                                                                                                                                                                                                       | EngineInterface                                             |
| ZIM export                   | Export saved pages and sites as `.zim` archives, as part of page archiving, port existing Ruby ZIM tooling to Swift                                                                                                                                                                                                                                         | Page archiving, Fetch                                       |
| Outbox                       | Persistent social posting in the app: write once, publish to many places                                                                                                                                                                                                                                                                                    | Fetch, Cookies, the extension system                        |
| One feed for everything      | A reader for all of a person's feeds and social timelines in one place, with duplicates removed                                                                                                                                                                                                                                                             | RSS/Atom, Fetch                                             |
| Agent/LLM chat panel         | A side panel that can read the current page and answer, summarize, or act on it, model is the user's choice, local or remote                                                                                                                                                                                                                                | BrowserUI, DOM, reader mode                                 |
| Agent panel, local first     | The agent/LLM panel above with a local-only option (Apple's on-device Foundation Models, or models a person runs themselves, such as through Ollama), or bring your own key or account for remote providers. Needs very strict security, privacy, and sandboxing: what the agent can read, what it can do, and where data goes                              | Agent/LLM chat panel, WebSecurity, Processes                |
| Sherlock and Watson, again   | Channels that query web services and show structured results natively (search, dictionary, flights, stocks, shipping), in the spirit of Apple's Sherlock and Karelia's Watson, rebuilt for today, probably as extensions                                                                                                                                    | Fetch, the extension system                                 |
| Desktop widgets              | A web page or a clipping of one as a desktop or home screen widget                                                                                                                                                                                                                                                                                          | WidgetKit, Raster or WebKit snapshots                       |

### Media formats and licenses

The point of making formats extensions is licensing, not just size.
The project itself is public domain (CC0), and what ships inside the app must not change that or block distribution:

- **Built in, through Apple's frameworks:** everything `AVFoundation` and `VideoToolbox` already decode (`H.264`, `HEVC`, `AAC`, `MP3`, `ALAC`, `ProRes`, and on recent hardware `AV1`). Apple carries the codec patent licenses.
- **Built in, if needed, from permissively licensed decoders:** formats whose reference decoders are BSD-style and royalty-free, such as `AV1` (`dav1d`), `VP8` and `VP9` (`libvpx`), Opus, Vorbis, and `FLAC`.
- **Extensions only, separately downloaded and installed by the person:** anything under the GPL or LGPL (`FFmpeg` in most useful builds, `libVLC`) or covered by codec patents that need a license (some MPEG-2, AC-3 and E-AC-3, and others). Keeping these out of the app keeps its license simple and its App Store distribution lower-risk. The risk is specific: a copyright holder of bundled third-party GPL code can object that the App Store's terms add restrictions the GPL forbids, as one of VLC’s did in 2011, and Apple pulled the app until VLC relicensed. It is a contested reading, not a rule. A project shipping its own GPL code is fine, since a license binds recipients, not owners (WordPress for iOS and Signal ship this way), and Apple now lets developers supply their own license terms. LGPL libraries can comply on iOS as embedded dynamic frameworks or with object files for relinking, though a person cannot swap a library inside a signed app, which some read as defeating the LGPL’s purpose.
- **Each extension declares** the formats and containers it handles (by MIME type and file signature, through `MIMESniffing`), its license, and its source, so the "install the extension for this format" prompt can say exactly what is being installed and under what terms.
- **Open questions:** how extensions are sandboxed (decoders parse untrusted input and are a classic attack surface), whether iOS allows installing them at all, and who hosts them. (Get real legal advice before shipping any of this.)

## Platform notes

- Separate macOS and iOS/iPadOS builds are fine where needed. Shared code is the default.
- A system library present on macOS but not iOS gets bundled for iOS behind the same Swift wrapper, so that callers do not care.
- What to verify per component before leaning on it: what each OS ships and exposes publicly (compression codecs, font formats, image formats).

### System C libraries

Checked against the macOS 27.2 and iOS 27.2 SDKs in Xcode 27.2. "Importable" means the SDK ships a Swift-importable module, so it is public API on that platform. A library that is present but not importable has no public headers there: treat it as unavailable.

| Library                                      | Swift module   | macOS                   | iOS/iPadOS              |
| -------------------------------------------- | -------------- | ----------------------- | ----------------------- |
| Apple Archive                                | `AppleArchive` | importable              | importable              |
| Compression (zlib, LZ4, LZMA, LZFSE, Brotli) | `Compression`  | importable              | importable              |
| ICU                                          | `ICU`          | importable              | importable              |
| libxml2                                      | `libxml2`      | importable              | importable              |
| SQLite                                       | `SQLite3`      | importable              | importable              |
| zlib                                         | `zlib`         | importable              | importable              |
| libxslt                                      | `libxslt`      | importable              | present, not importable |
| libcurl                                      | none           | present, headers only   | absent                  |
| libffi                                       | none           | present                 | absent                  |
| expat, bzip2, liblzma, libarchive, iconv     | none           | present, not importable | present, not importable |

Use these only where they are not the thing being built. An XML parser for feeds may sit on libxml2. The HTML parser may not.

## Risks and open questions

- **iOS engine policy.** Today Apple restricts non-WebKit engines on iOS by region and entitlement (`BrowserEngineKit`). The project's working assumption is that Apple will allow, or be required by regulators to allow, third-party rendering and JavaScript engines, as other browser makers have pushed for. So nothing is designed around today's restriction. Until it changes, the seams above keep the iOS app shippable with WebKit and JavaScriptCore.
- **JIT on iOS.** Writable-executable memory needs entitlements a third party may not get today. The interpreter comes first and must be fast on its own, but nothing may rule out a JIT where a platform allows one.
- **Sandboxing on iOS.** Multi-process isolation outside `BrowserEngineKit` is limited. Processes may be macOS-first.
- **Scope.** The web platform is enormous. Milestones are ordered so that every stop along the way is still a working thing.
- **Swift performance traps.** `ARC` traffic and existential overhead in hot paths (`DOM`, `GC` heap, interpreter loop) need deliberate data-structure choices: indices into arenas rather than class graphs, noncopyable types where they help.
- **Percentages are a proxy.** A conformance spec pass count rises when the engine improves, but also when the harness learns to run more pages or a measurement moves. Milestone demos are the check that the browser itself got better.
- **Merge throughput.** With many contributors, the bottleneck becomes merging, not writing. A merge queue was tried and dropped: with few macOS runners its check timeout removed pull requests before their runs started.
- **CI is the only reviewer.** With auto-merge, anything the checks do not cover is unchecked. Conformance ratchets and contract changes limited to their own PRs carry the weight a human reviewer would.
- **Contributor drift.** Many contributors means many small design decisions made in isolation. Contracts, fixtures, and conformance suites are the guard rails. Each package's `AGENT.md` and `decisions/` state its scope and choices.
- **Naming.** The browser, the rendering engine, and the JavaScript engine are all unnamed.

## Order from here

1. **Our JavaScript engine behind the seam (J-8):** the embedding API and generated bindings, so WPT pages run on our engine as well as JavaScriptCore.
2. **Real pages render (E-7, E-11, E-10):** inline layout, images, backgrounds, then Acid1 and flexbox, measured by reftests and a fixed set of real sites.
3. **Conformance where it is lowest:** CSS properties Style does not know yet, `Intl`, workers… which unlock much of WPT.
4. **A daily-driver app (A-4, A-5, A-7)** on WebKitEngine, in parallel, so the browser is usable while the engines mature.
5. **Later:** Metal compositor and smooth scrolling (E-14), performance, multiple processes, the iOS target (A-3).
