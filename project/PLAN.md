# Plan

Status: draft, 2026-12-03.
Component names below are descriptive placeholders, not final names.

## Principles

- Small moves. Every step ends in something runnable or testable.
- Vertical slices over horizontal layers: an ugly page on screen beats a perfect tokenizer nobody calls.
- Built to be worked on by many agents at once. Parallelism is a design constraint, not a nice-to-have (see Repo layout and parallel work).
- Each component is its own Swift package in its own folder of one shared repo, with its own `Package.swift`, `script/` folder, tests, and CHANGELOG.
- Components talk through small, plain-data interfaces so they can be built and tested alone.
- Contract first: the interface types and fixtures between two components land before either side is built, so both sides can start at once.
- Conformance suites are the spec for "done": html5lib-tests, web-platform-tests (WPT), test262.
- WebKit is the bootstrap engine and the reference oracle (render the same page in both, diff the output).
- Lean on Apple frameworks for everything that is not the engine itself: CoreText, CoreGraphics, Metal, ImageIO, Network, Security, Compression, AVFoundation, SQLite.
- Swift 6 strict concurrency from day one. Swift Testing. SwiftUI only.
- Interpreter before JIT. Correct before fast. Single process before multi-process.

## Repo layout and parallel work

One git repo, one folder per component. Git conflicts come from two branches editing the same file, not from sharing a repo, so the layout is designed to leave almost no shared files.

```txt
browser/                  github.com/oncemoreintotheabyss/browser (public)
  project/PLAN.md         this file
  Apps/Browser/           Xcode project; thin shell, logic lives in packages
  Packages/
    HTMLParser/           Package.swift, Sources/, Tests/, script/, CHANGELOG.md
    CSSParser/
    JSLexer/
    ...
  script/                 repo-wide: runs each package's scripts
```

### Rules that keep agents out of each other's way

- **One task, one package, one worktree, one PR.** Each agent works in its own git worktree on its own branch and touches one package folder.
- **No shared hot files.** No root `Package.swift` listing every package, no root CHANGELOG, no central registry file that every new feature has to edit. Each package has its own.
- **Shared files change in their own PRs.** CI config, the package template, lint config: rare, small, and never bundled with feature work.
- **Interface changes go first and alone.** A change to a contract between packages is its own PR, merged before the work that depends on it fans out. Being in one repo makes this a single atomic change across both sides.
- **Small PRs, merged fast.** Short-lived branches are the main defense against conflicts. CI on each pull request, and again on `main` after each merge, keeps `main` green.
- **Agents merge on their own (for now).** A PR merges automatically once CI is green: tests, lint, format, and no drop in that package's conformance pass count. No human review per PR. The human role is product owner and system architect: sets direction, owns contracts and the plan, reviews demos at milestones.
- **CI is path-filtered.** A PR touching `Packages/HTMLParser` tests that package and its dependents only, so tracks do not wait on each other.
- **Tasks are claimed before they are started** (GitHub issues, one per task) so two agents never pick up the same work.
- **Conformance suites are fetched, not committed.** html5lib-tests, test262, and WPT are pinned to a commit and downloaded by `script/bootstrap` into a cache shared across worktrees.
- **The app's Xcode project uses folder-synchronized groups**, so adding a file does not edit the project file.

### Parallelism inside a package

Folders stop conflicts between components. Inside a big component, work is split so that tasks map to separate files:

- One file per spec unit: per tokenizer state group, per CSS property, per layout mode, per JS builtin, per bytecode instruction family.
- Expected-failure lists for conformance suites are one file per upstream test file, not one giant list.
- Registration points (a table of all CSS properties, all builtins) are the remaining hot spots. Keep them one line per entry, alphabetized, so concurrent additions merge cleanly.

### Where the real blocking is

Not git. Dependency chains: Layout wants Style's output, Style wants Selectors, and so on. The fix is contract first:

- Land the output types of each stage (parsed stylesheet, computed style, layout tree, display list) early, with hand-written fixtures.
- Downstream components build against the fixtures while upstream is still being written.
- Example: Layout starts on day one from fixture computed styles and a fake text measurer, long before Style exists.

With that in place, every component in the tables below can have agents on it at the same time, not just the leaves.

### When to split a package into its own repo

When it is stable and useful outside this project (URL, Encoding, HTMLParser, the JS engine as a whole). Not before.

## The seam: engine interface

The app never imports WebKit or the Swift engine directly. It imports one package that defines the engine protocol; each engine is an adapter package conforming to it.

```txt
BrowserApp ──> EngineInterface <── WebKitEngine   (wraps WebKit's SwiftUI WebView/WebPage)
                                <── SwiftEngine    (wraps our engine)
```

What the interface covers, grown only as the app needs it:

- A SwiftUI view for the page content
- Navigation commands: load, reload, stop, back, forward
- Observable state: URL, title, loading, progress, back/forward availability, favicon
- Later: find in page, zoom, downloads, new-window and permission requests, JS dialogs, session restore, snapshots

Engine choice is per tab, switchable at runtime. That makes side-by-side comparison a feature of the app, not just of the test rig.

### Two seams, not one

Swapping whole engines per tab is the outer seam. There is an inner one too: the renderer and the JavaScript engine must be swappable independently. Any of these combinations should be a configuration, not a rewrite:

| Renderer | JavaScript engine | Why it matters |
| --- | --- | --- |
| WebKit | JavaScriptCore | What ships on iOS under today's rules |
| Our renderer | JavaScriptCore | Our renderer runs real pages before our JavaScript engine is ready |
| Our renderer | Our JavaScript engine | The goal |
| WebKit | Our JavaScript engine | Not possible through WebKit's API; listed so nobody assumes it |

So the renderer reaches script only through a protocol that JavaScriptCore could also implement: running scripts and callbacks, the event loop's `ScriptEngine` seam, and the bindings layer between the DOM and a script engine. Nothing in the renderer may import our JavaScript engine's packages directly.

### The JavaScript engine is standalone

Like V8 or JavaScriptCore, the JavaScript engine depends on nothing from the browser: no DOM, no style, no layout. `JSShell` runs it alone. The browser embeds it through generated bindings.

Its embedding API grows from what the bindings and the event loop need, and is frozen and extracted to its own repository once it settles. While it grows, avoid choices that would make freezing it hard later: no browser types in its public API, no assumption that it is the only engine in the process, no global state, and nothing that rules out a JIT on platforms that allow one.

## Components

Tracks: **A** app, **E** rendering engine, **J** JavaScript engine, **N** networking, **P** platform services, **T** tooling.

"Leaf" means no dependency on our other components, so it can start today, in parallel with everything else.

### A: App

| #   | Component       | Does                                                                                                                                               | Depends on  | Leaf |
| --- | --------------- | -------------------------------------------------------------------------------------------------------------------------------------------------- | ----------- | ---- |
| A1  | EngineInterface | The engine protocol and shared value types                                                                                                         | none        | yes  |
| A2  | WebKitEngine    | Adapter: WebKit behind A1                                                                                                                          | A1          |      |
| A3  | BrowserApp      | macOS + iOS/iPadOS SwiftUI app: windows, tabs, address bar, navigation. Built as the `BrowserUI` package plus a thin Xcode shell in `Apps/Browser` | A1          |      |
| A4  | BrowserData     | History, bookmarks, session restore, settings (SwiftData/SQLite)                                                                                   | none        | yes  |
| A5  | SwiftEngine     | Adapter: our engine behind A1                                                                                                                      | A1, E-track |      |

### E: Rendering engine

| #   | Component     | Does                                                                                                   | Depends on                             | Leaf |
| --- | ------------- | ------------------------------------------------------------------------------------------------------ | -------------------------------------- | ---- |
| E1  | URL           | WHATWG URL parsing and serialization (evaluate Foundation `URL` against WPT URL tests first)           | none                                   | yes  |
| E2  | Encoding      | WHATWG Encoding: sniffing and decoding bytes to text                                                   | none                                   | yes  |
| E3  | HTMLParser    | Tokenizer and tree builder; emits tree-construction events, not DOM nodes                              | none                                   | yes  |
| E4  | DOM           | Node tree, mutation, events, ranges                                                                    | none                                   | yes  |
| E5  | CSSParser     | CSS Syntax: tokenizer, rules, declarations, values                                                     | none                                   | yes  |
| E6  | Selectors     | Selector parsing, matching, specificity                                                                | E5; node access via protocol           |      |
| E7  | Style         | Cascade, inheritance, computed values, custom properties, media queries                                | E5, E6                                 |      |
| E8  | Layout        | Box tree, then block, inline, flex, grid, table, positioned, floats                                    | E7 output; text measuring via protocol |      |
| E9  | Text          | Font matching, shaping, line breaking, bidi on CoreText                                                | none                                   | yes  |
| E10 | Paint         | Display list from layout tree; stacking contexts                                                       | E8 output                              |      |
| E11 | Raster        | Display list to pixels: CoreGraphics first, Metal later                                                | none (consumes display list type)      | yes  |
| E12 | Compositor    | Layers, scrolling, animations, hit testing                                                             | E10, E11                               |      |
| E13 | Images        | Decoding via ImageIO; animated images                                                                  | none                                   | yes  |
| E14 | SVG           | SVG parsing and rendering                                                                              | E4, E7, E11                            |      |
| E15 | EventLoop     | HTML event loop, task queues, timers, rendering opportunities                                          | none                                   | yes  |
| E16 | Document      | Glue: navigation, document lifecycle, loading pipeline, input events, forms, focus, selection, editing | most of E                              |      |
| E17 | Accessibility | Accessibility tree exposed through SwiftUI accessibility                                               | E4, E8                                 |      |
| E18 | Media         | `<audio>`/`<video>` on AVFoundation                                                                    | E16                                    |      |
| E19 | Canvas        | 2D canvas on CoreGraphics; WebGL/WebGPU much later                                                     | E11, J-track                           |      |
| E20 | MathML        | MathML Core layout and rendering: fractions, radicals, scripts, stretchy operators, math fonts         | E4, E7, E8, E9                         |      |

E3/E4, E6/E4, and E8/E9 are decoupled by protocols so each side can be developed and tested without the other.

### J: JavaScript engine

| #   | Component     | Does                                                  | Depends on  | Leaf |
| --- | ------------- | ----------------------------------------------------- | ----------- | ---- |
| J1  | JSLexer       | Tokens, including regex and template literal contexts | none        | yes  |
| J2  | JSParser      | AST, early errors, scope analysis                     | J1          |      |
| J3  | JSBytecode    | Compiler from AST to bytecode                         | J2          |      |
| J4  | JSInterpreter | Bytecode VM, execution contexts, realms               | J3          |      |
| J5  | JSHeap        | Object model, shapes, garbage collector               | none        | yes  |
| J6  | JSBuiltins    | Object, Function, Array, String, Promise, Proxy, etc. | J4, J5      |      |
| J7  | JSRegExp      | Regex compiler and matcher                            | none        | yes  |
| J8  | JSNumerics    | Number-to-string, string-to-number, BigInt            | none        | yes  |
| J9  | JSIntl        | Intl and Temporal over Foundation/ICU                 | J6          |      |
| J10 | JSModules     | Module loading and linking                            | J4          |      |
| J11 | WebIDL        | IDL parser and Swift binding code generator           | none        | yes  |
| J12 | Bindings      | Generated glue between J-track and E4/E16             | J6, J11, E4 |      |
| J13 | WebAssembly   | Much later                                            | J4          |      |
| J14 | JIT           | Much later; platform restrictions on iOS (see Risks)  | J4          |      |

Until J-track is usable, SwiftEngine can run scripts on system JavaScriptCore behind a small script-engine protocol, the same bootstrap trick as WebKit for the app.

### N: Networking

Split out of platform services on 2026-12-04, once it was clear most of that track was networking. Old numbers: N1 was P1, N2 was P2, N3 was P3, N4 was P5.

| #   | Component    | Does                                                                                        | Depends on | Leaf |
| --- | ------------ | ------------------------------------------------------------------------------------------- | ---------- | ---- |
| N1  | Fetch        | The Fetch standard on its own HTTP over Network.framework: requests, redirects, CORS, referrer policy | E1         |      |
| N2  | HTTPCache    | HTTP caching semantics                                                                      | none       | yes  |
| N3  | Cookies      | Cookie parsing, storage, partitioning                                                       | E1         |      |
| N4  | Security     | Origins, CSP, mixed content, HSTS, permissions policy, sandbox flags (package `WebSecurity`) | E1         |      |
| N5  | MIMESniffing | MIME types and the MIME Sniffing standard                                                   | none       | yes  |

### P: Platform services

Old numbers: P1 was P4, P2 was P6, P3 was P7.

| #   | Component | Does                                                               | Depends on       | Leaf |
| --- | --------- | ------------------------------------------------------------------ | ---------------- | ---- |
| P1  | Storage   | localStorage, sessionStorage, IndexedDB, Cache API on SQLite       | none             | yes  |
| P2  | Processes | Multi-process split and sandboxing (XPC on macOS; iOS options TBD) | everything       |      |
| P3  | Workers   | Web workers, service workers                                       | J-track, E15, N1 |      |

### T: Tooling

| #   | Component         | Does                                                                    | Depends on   | Leaf |
| --- | ----------------- | ----------------------------------------------------------------------- | ------------ | ---- |
| T1  | ConformanceRunner | Runs html5lib-tests, test262, WPT subsets; tracks pass counts over time | none         | yes  |
| T2  | HeadlessShell     | CLI: URL or file in; DOM dump, layout tree dump, or PNG out             | E-track      |      |
| T3  | VisualDiff        | Renders a page in WebKitEngine and SwiftEngine, diffs the images        | A2, A5       |      |
| T4  | DevTools          | Inspector, console, network panel                                       | E16, J-track |      |
| T5  | PackageTemplate   | Package template: `script/*`, lint and format config, path-filtered CI  | none         | yes  |

## Dependency shape

```txt
Leaves (start any time, in parallel):
  A1 A4 E1 E2 E3 E4 E5 E9 E11 E13 E15 J1 J5 J7 J8 J11 N2 N5 P1 T1 T5

First joins:
  A1 ─> A2 ─> A3                         (browser that works, on WebKit)
  E3 + E4 ─> parsed document
  E5 ─> E6 ─> E7 ─> E8 ─> E10 ─> E11   (pixels)
  J1 ─> J2 ─> J3 ─> J4 ─> J6            (running scripts)

Late joins:
  E16 (Document)    ties E-track together
  J12 (Bindings)    ties J-track to E-track
  A5  (SwiftEngine) ties E-track to the app
```

## Milestones

Each milestone is a demo, not a layer. The tracks advance independently.

### Track A: app

|   # | Milestone                               | Demo                                                     |
| --: | --------------------------------------- | -------------------------------------------------------- |
| A-0 | Repo, package template, scripts         | `script/test` is green on an empty package               |
| A-1 | EngineInterface + WebKitEngine          | One window, one hardcoded URL, rendered via the protocol |
| A-2 | Address bar, back/forward/reload        | Usable single-tab browser on macOS                       |
| A-3 | iOS/iPadOS target                       | Same app on a phone and tablet                           |
| A-4 | Tabs and windows                        | Daily-driver shape                                       |
| A-5 | History, bookmarks, session restore     | Survives a relaunch                                      |
| A-6 | Second engine slot                      | A stub engine that renders "hello" proves the swap works |
| A-7 | Downloads, find in page, zoom, settings | Fills in as needed                                       |

### Track E: rendering engine

|    # | Milestone                                                | Demo                                           |
| ---: | -------------------------------------------------------- | ---------------------------------------------- |
|  E-0 | HTML tokenizer                                           | html5lib tokenizer tests passing               |
|  E-1 | Tree builder + minimal DOM                               | CLI prints a DOM tree for an HTML file         |
|  E-2 | CSS parser                                               | CLI prints parsed stylesheets                  |
|  E-3 | Selectors + cascade                                      | CLI prints computed styles per element         |
|  E-4 | Block layout with text                                   | CLI writes a PNG of a text-only page           |
|  E-5 | SwiftEngine adapter                                      | That page shows up in a browser tab            |
|  E-6 | Fetch + links                                            | Click from page to page on simple static sites |
|  E-7 | Inline layout, images, colors, borders, backgrounds      | Simple real-world pages are recognizable       |
|  E-8 | Scrolling, hit testing, text selection                   | Feels like a page, not a picture               |
|  E-9 | Forms and input                                          | Submit a search form                           |
| E-10 | Flexbox                                                  |                                                |
| E-11 | Positioned layout, floats, tables                        | Acid1 renders correctly                        |
| E-12 | Grid                                                     |                                                |
| E-13 | Scripts via JavaScriptCore bootstrap + first bindings    | DOM-manipulating pages work                    |
| E-14 | Metal raster, compositor, animations                     | Smooth scrolling                               |
| E-15 | MathML                                                   | Fractions, roots, and scripts render in a page |
| E-16 | Onward: SVG, canvas, media, accessibility, multi-process |                                                |

### Track J: JavaScript engine

|   # | Milestone                                             | Demo                                                    |
| --: | ----------------------------------------------------- | ------------------------------------------------------- |
| J-0 | Lexer                                                 | Tokenizes test262 sources                               |
| J-1 | Parser                                                | test262 parse tests passing                             |
| J-2 | Bytecode + interpreter core                           | CLI REPL: arithmetic, variables, functions, closures    |
| J-3 | Object model + GC                                     | Objects, prototypes, arrays; survives allocation stress |
| J-4 | Core builtins                                         | test262 pass count climbing; tracked per commit         |
| J-5 | Exceptions, iterators, generators, async              |                                                         |
| J-6 | RegExp                                                |                                                         |
| J-7 | Modules                                               |                                                         |
| J-8 | Embedding API + WebIDL bindings                       | Replaces JavaScriptCore in SwiftEngine                  |
| J-9 | Onward: Intl, Temporal, performance, WebAssembly, JIT |                                                         |

### Track N: networking

|   # | Milestone | Demo |
| --: | --- | --- |
| N-0 | Fetch, MIME sniffing, cookies | Simple static sites load over HTTP/1.1, with cookies (done in large part) |
| N-1 | Real-world loading | Compressed and streamed responses and connection reuse: everyday sites load correctly and quickly |
| N-2 | HTTP/2 | Pages from HTTP/2-only servers load; many requests share one connection |
| N-3 | HTTP cache | Revisits are served from cache, with correct revalidation |
| N-4 | Web security | CSP, mixed content, and HSTS are enforced on loads |
| N-5 | HTTP/3 | Over QUIC, when a server offers it |

### Track P: platform services

|   # | Milestone | Demo |
| --: | --- | --- |
| P-1 | Storage | `localStorage` and IndexedDB persist across launches |
| P-2 | Processes | Each site's content runs in its own sandboxed process (macOS first) |
| P-3 | Workers | Web workers and service workers run scripts off the page |

## Measuring progress: test suites

Three suites are the real yardsticks. The Acid tests are demo milestones. The rest are narrower suites for single components.

### The main three

| Suite                    | Covers                                                                              | Notes                                                                                                                            |
| ------------------------ | ----------------------------------------------------------------------------------- | -------------------------------------------------------------------------------------------------------------------------------- |
| web-platform-tests (WPT) | Nearly everything: HTML, CSS, DOM, URL, Encoding, Fetch, SVG, MathML, accessibility | The shared suite all engines use. wpt.fyi shows pass rates per browser, and the yearly Interop effort picks focus areas from it. |
| test262                  | JavaScript language and built-ins                                                   | The official ECMAScript suite. test262.fyi compares engines.                                                                     |
| html5lib-tests           | HTML tokenizer and tree construction                                                | Plain data files, usable without a JavaScript engine.                                                                            |

Most of WPT needs a working JavaScript engine and DOM bindings to run. Until then only its data files (URL, Encoding, IDNA) and its reference-image tests are usable.

### Acid tests

Pass/fail pictures: good milestone demos, poor progress meters.

| Test  | Year | Exercises                                                                                                                    |
| ----- | ---: | ---------------------------------------------------------------------------------------------------------------------------- |
| Acid1 | 1998 | CSS1 box model, floats                                                                                                       |
| Acid2 | 2005 | CSS 2.1 positioning, tables, generated content, error handling; the smiley face                                              |
| Acid3 | 2008 | 100 subtests across DOM, JavaScript, SVG, and CSS; standards have moved since, so even current browsers do not all score 100 |

### Narrower conformance suites

| Area             | Suite                                                                                 | Whose job here    |
| ---------------- | ------------------------------------------------------------------------------------- | ----------------- |
| Unicode text     | Unicode's own test files: bidi, line breaking, grapheme breaking, normalization, IDNA | E9 Text, E1 URL   |
| Text shaping     | unicode-org text-rendering-tests                                                      | Mostly CoreText's |
| WebAssembly      | The WebAssembly spec test suite                                                       | J13 WebAssembly   |
| WebGL and WebGPU | Khronos WebGL conformance suite; WebGPU CTS                                           | E19 Canvas        |
| PNG              | PngSuite                                                                              | Mostly ImageIO's  |
| SVG              | W3C SVG 1.1 test suite; resvg's test collection                                       | E14 SVG           |
| MathML           | WPT `mathml/`; Mozilla's MathML torture test as a visual check                        | E20 MathML        |
| HTTP caching     | cache-tests.fyi                                                                       | N2 HTTPCache      |
| HTTP/2           | h2spec                                                                                | URLSession's      |
| JSON             | JSONTestSuite                                                                         | J6 JSBuiltins     |

### Performance, not correctness

Speedometer, JetStream, and MotionMark are the current browser benchmarks. They matter only once things work.

### How they are used here

- Now: a ratchet inside each package on html5lib-tests, test262, and WPT data files. Pass counts may only go up.
- Layout milestones: Acid1 at E-11, then Acid2 once generated content and the rest of CSS 2.1 are in.
- Once scripts run: one WPT pass count as the project's headline number, tracked over time.
- Later still: Acid3, then the performance benchmarks.

## Maybe: things in and around a browser

An unordered collection of web and internet related things that may or may not make sense in or around a browser. Nothing here is committed to, scheduled, or blocking. Each would be its own package, so any of them can be picked up independently, and most are useful outside the browser too.

| Idea                | What it could be                                                     | Leans on                                      |
| ------------------- | -------------------------------------------------------------------- | --------------------------------------------- |
| RSS/Atom            | Feed parsing, discovery from a page, a built-in feed reader          | XML parsing, N1 Fetch                         |
| Podcasts            | Podcast feeds on top of RSS/Atom: subscriptions, playback, downloads | RSS/Atom, E18 Media                           |
| PDF viewer          | Viewing PDFs in a tab                                                | PDFKit to start; our own later, on E11 Raster |
| LaTeX to HTML/PDF   | Rendering LaTeX documents or fragments                               | E20 MathML, HTML to PDF                       |
| Markdown to HTML    | Rendering `.md` files and URLs as pages                              | E3 HTMLParser output types                    |
| HTML to PDF         | Print and save-as-PDF; paged layout                                  | E8 Layout (pagination), E10 Paint             |
| Reader mode         | Extracting the article from a page and restyling it                  | E4 DOM, E7 Style                              |
| Built-in ad blocker | Blocking requests and hiding elements from filter lists              | N1 Fetch, E6 Selectors                        |

Others in the same spirit, to keep or strike:

| Idea                               | What it could be                                                                                                                                                  | Leans on                                      |
| ---------------------------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------- | --------------------------------------------- |
| Tracker and cookie-banner blocking | Same machinery as the ad blocker, different lists                                                                                                                 | Ad blocker, N3 Cookies                        |
| Page archiving                     | Saving a page as a single self-contained file                                                                                                                     | N1 Fetch, E16 Document                        |
| Translation                        | Translating a page in place                                                                                                                                       | Apple's Translation framework                 |
| Text to speech                     | Reading a page or reader-mode article aloud                                                                                                                       | Reader mode, AVFoundation                     |
| Gemini and Gopher                  | Other small-internet protocols behind the same tab UI                                                                                                             | A1 EngineInterface                            |
| JSON, XML, and plain-text viewers  | Readable rendering of non-HTML responses                                                                                                                          | E16 Document                                  |
| User styles and user scripts       | Per-site CSS and JavaScript supplied by the user                                                                                                                  | E7 Style, J-track                             |
| Agent/LLM chat panel               | A side panel that can read the current page and answer, summarize, or act on it; model is the user's choice, local or remote                                      | A3 BrowserApp, E4 DOM, reader mode            |
| Features built as extensions       | An extension system the browser's own optional features are built on (ad blocker, reader mode, feed reader), so they prove the API and can be removed or replaced | WebExtensions-style API, J-track, N4 Security |

### Optional features, built in or as extensions

Further ideas, each a candidate for an optional built-in feature or an extension on the system above. Very experimental, to keep or strike:

| Idea | What it could be | Leans on |
| --- | --- | --- |
| Native media players | Replace the audio and video players on sites such as YouTube, Vimeo, Bandcamp, and Spotify with simpler native ones | E18 Media, AVFoundation, the extension system |
| A player for every format | An audio and video player for far more than AVFoundation plays, closer to VLC: a small built-in player plus format extensions. Opening a file or stream the browser cannot play offers to install the extension for it in one click, the way a code editor offers the extension for a language it does not know yet. See "Media formats and licenses" below | E18 Media, AVFoundation, the extension system |
| ZIM export | Export saved pages and sites as `.zim` archives, as part of page archiving; port the owner's existing Ruby ZIM tooling to Swift | Page archiving, N1 Fetch |
| Outbox | Persistent social posting in the app: write once, publish to many places | N1 Fetch, N3 Cookies, the extension system |
| One feed for everything | A reader for all of a person's feeds and social timelines in one place, with duplicates removed | RSS/Atom, N1 Fetch |
| Agent panel, local first | The agent/LLM panel above with a local-only option (Apple's on-device Foundation Models, or models a person runs themselves, such as through Ollama), or bring your own key or account for remote providers. Needs very strict security, privacy, and sandboxing: what the agent can read, what it can do, and where data goes | Agent/LLM chat panel, N4 Security, P2 Processes |
| Desktop widgets | A web page or a clipping of one as a desktop or home screen widget | WidgetKit, E11 Raster or WebKit snapshots |
| Sherlock and Watson, again | Channels that query web services and show structured results natively (search, dictionary, flights, stocks, shipping), in the spirit of Apple's Sherlock and Karelia's Watson, rebuilt for today, probably as extensions | N1 Fetch, the extension system |

#### Media formats and licenses

The point of making formats extensions is licensing, not just size. The project itself is public domain (CC0), and what ships inside the app must not change that or block distribution:

- **Built in, through Apple's frameworks:** everything AVFoundation and VideoToolbox already decode (H.264, HEVC, AAC, MP3, ALAC, ProRes, and on recent hardware AV1). Apple carries the codec patent licenses.
- **Built in, if needed, from permissively licensed decoders:** formats whose reference decoders are BSD-style and royalty-free, such as AV1 (dav1d), VP8 and VP9 (libvpx), Opus, Vorbis, and FLAC.
- **Extensions only, separately downloaded and installed by the person:** anything under the GPL or LGPL (FFmpeg in most useful builds, libVLC) or covered by codec patents that need a license (some MPEG-2, AC-3 and E-AC-3, and others). Keeping these out of the app keeps its license simple and its App Store distribution low-risk. The risk is specific: a copyright holder of bundled third-party GPL code can object that the App Store's terms add restrictions the GPL forbids, as one of VLC's did in 2011, and Apple pulled the app until VLC relicensed. It is a contested reading, not a rule: a project shipping its own GPL code is fine, since a license binds recipients, not owners (WordPress for iOS and Signal ship this way), and Apple now lets developers supply their own license terms. LGPL libraries can comply on iOS as embedded dynamic frameworks or with object files for relinking, though a person cannot swap a library inside a signed app, which some read as defeating the LGPL's purpose.
- **Each extension declares** the formats and containers it handles (by MIME type and file signature, through `MIMESniffing`), its license, and its source, so the "install the extension for this format" prompt can say exactly what is being installed and under what terms.
- **Open questions:** how extensions are sandboxed (decoders parse untrusted input and are a classic attack surface), whether iOS allows installing them at all, and who hosts them. Get real legal advice before shipping any of this.

## Platform notes

- Separate macOS and iOS/iPadOS builds are fine where needed; shared code is the default.
- A system library present on macOS but not iOS gets bundled for iOS behind the same Swift wrapper, so callers do not care.
- To verify per component before leaning on it: what each OS ships and exposes publicly (compression codecs, font formats, image formats).

### System C libraries

Checked against the macOS 27.2 and iOS 27.2 SDKs in Xcode 27.2. "Importable" means the SDK ships a Swift-importable module, so it is public API on that platform. A library that is present but not importable has no public headers there: treat it as unavailable.

| Library                                      | Swift module   | macOS                   | iOS/iPadOS              |
| -------------------------------------------- | -------------- | ----------------------- | ----------------------- |
| libxml2                                      | `libxml2`      | importable              | importable              |
| SQLite                                       | `SQLite3`      | importable              | importable              |
| zlib                                         | `zlib`         | importable              | importable              |
| ICU                                          | `ICU`          | importable              | importable              |
| Compression (zlib, LZ4, LZMA, LZFSE, Brotli) | `Compression`  | importable              | importable              |
| Apple Archive                                | `AppleArchive` | importable              | importable              |
| libxslt                                      | `libxslt`      | importable              | present, not importable |
| libcurl                                      | none           | present, headers only   | absent                  |
| libffi                                       | none           | present                 | absent                  |
| expat, bzip2, liblzma, libarchive, iconv     | none           | present, not importable | present, not importable |

Use these only where they are not the thing being built. An XML parser for feeds may sit on libxml2; the HTML parser may not.

## Risks and open questions

- **iOS engine policy.** Today Apple restricts non-WebKit engines on iOS by region and entitlement (BrowserEngineKit). The project's working assumption is that Apple will allow, or be required by regulators to allow, third-party rendering and JavaScript engines, as other browser makers have pushed for. So nothing is designed around today's restriction. Until it changes, the two seams above keep the iOS app shippable with WebKit and JavaScriptCore.
- **JIT on iOS.** Writable-executable memory needs entitlements a third party may not get today. The interpreter comes first and must be fast on its own, but nothing may rule out a JIT where a platform allows one.
- **Sandboxing on iOS.** Multi-process isolation outside BrowserEngineKit is limited. P2 (processes) may be macOS-first.
- **Scope.** The web platform is enormous. Milestones are ordered so that every stop along the way is still a working thing.
- **Swift performance traps.** ARC traffic and existential overhead in hot paths (DOM, GC heap, interpreter loop) need deliberate data-structure choices early: indices into arenas rather than class graphs, noncopyable types where they help.
- **GC design in Swift.** A tracing collector alongside ARC is the hardest single design problem in J-track. Prototype J5 early and alone.
- **Merge throughput.** With many agents, the bottleneck becomes merging, not writing. Needs fast per-package CI. A merge queue was tried and dropped: with few macOS runners its check timeout removed pull requests before their runs started.
- **CI is the only reviewer.** With auto-merge, anything CI does not check is unchecked. Conformance ratchets (pass counts may only go up) and contract changes limited to their own PRs carry the weight a human reviewer would.
- **Agent drift.** Many agents means many small design decisions made in isolation. Contracts, fixtures, and conformance suites are the guard rails; a short per-package `AGENT.md` states that package's scope and rules.
- **Naming.** Browser, engine, and JS engine names are all TBD.

## First moves

1. Create the repo with the layout above, plus T5: a package template (`script/bootstrap`, `setup`, `test`, `build`, `run`, `format`, `lint`, `cibuild`) and path-filtered CI.
2. Contracts: land the pipeline's interface types with fixtures (tree-construction events, parsed stylesheet, computed style, layout tree, display list, JS AST, bytecode).
3. Fan out. Initial wave, all in parallel:
   - A1 + A2 + A3 through milestone A-2: a working browser on WebKit.
   - E3 through milestone E-0: HTML tokenizer against html5lib-tests.
   - J1 through milestone J-0: JS lexer.
   - Every other leaf, and every non-leaf whose input contract has landed.
