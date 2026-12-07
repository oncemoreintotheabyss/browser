# Journal

How this got built, newest last within each day. Times are the owner's local time. The project is built mostly by AI agents (Claude), with the owner acting as product owner and architect and one Claude session acting as orchestrator: writing plans and briefs, launching agents, reading their reports, and closing issues. Each finished task's issue has a closing comment summarizing what landed; this journal is the thread between them.

## 2026-12-03

### Morning: a plan

The owner started with a README stating the goal (a browser, a rendering engine, and a JavaScript engine, all in Swift and SwiftUI, for Apple platforms only) and asked for a plan built for parallel work. The plan, now [`project/PLAN.md`](../project/PLAN.md), splits the work into about fifty components across five tracks (app, rendering engine, JavaScript engine, platform services, tooling), each its own Swift package, with WebKit as the bootstrap engine behind a swappable interface.

Two principles from that conversation shaped everything after:

- **Contracts first.** The plain-data types between pipeline stages land early with hand-written fixtures, so the stages on both sides can be built at the same time.
- **Conformance suites define done.** Each package keeps a ratchet over its upstream test suite: a list of expected failures that may only shrink.

### Midday: a repo that many agents can share

The organization and the repository were created, then a scaffold: one folder per package, repo-wide scripts that run each package's own scripts, a package generator, and CI that tests only what a change affects. The owner decided that agents may merge their own pull requests when CI is green, through a merge queue, with no human review per pull request. Several rules arrived as the owner noticed things: administrative files are always Markdown (`LICENSE.md`), agent instructions are `AGENT.md` rather than any one tool's file name, initialisms keep their capitalization (`HTTPParser`), changelogs are newest first.

The plan was turned into GitHub issues, milestones, labels, and a project board.

### Afternoon: the first wave

Eight agents started at once, one package each: the HTML tokenizer, the CSS tokenizer, the JavaScript lexer, URL parsing, text encoding, numeric conversions, the DOM, and the app on WebKit. Within about an hour and a half all eight had landed their scope. Two early lessons:

- **CI was the bottleneck.** Every change ran its macOS builds three times (on the pull request, in the queue, and on `main`), and merges took 15 to 25 minutes with eight agents queueing. CI moved to building once, in the merge queue.
- **Agents ran into the same lint conflicts independently.** SwiftLint rules that contradict `swift format` were turned off, and the shared guidance in `AGENT.md` grew from each agent's report.

The DOM agent chose the node storage by benchmarking four designs; the URL agent measured Foundation's `URL` against the standard's tests (399 of 915) before deciding to write a parser; the text encoding agent covered every encoding in the standard. As each agent finished, the next task in that area started: the HTML tree builder, the JavaScript parser, the display list and rasterizer, text on CoreText, selectors, the computed style contract and layout, and the JavaScript heap and garbage collector.

### An incident: screenshots

The first app agent checked its work by capturing the whole screen, which included the owner's other windows. It reported this itself and did nothing with the images. Every later brief restricted captures to the browser's own window.

### Late afternoon: the usage limit

Every running agent stopped at once when the session's usage limit for the model in use ran out. Their work was intact in their worktrees. Resuming a stopped agent kept it on the exhausted model, so each interrupted task was restarted as a fresh agent on another model, continuing in the stopped agent's worktree with a brief listing what had merged and what was left unpushed or uncommitted. Nothing was lost.

### Evening: the pieces join

- **Milestone E-1:** HTML parsed into the real DOM, with a tool that prints the tree. 3,898 of 3,904 tree-construction tests pass through the real DOM.
- **Milestone E-3:** the cascade, with a tool that prints computed styles.
- **Milestone J-2:** the JavaScript interpreter, with a REPL running arithmetic, functions, and closures.
- **Milestones E-5 and E-6:** the project's own engine in a browser tab, next to WebKit. It loaded example.com, danluu.com, and `http://info.cern.ch`, followed links, and went back and forward.

Fetch's own HTTP/1.1 client was written without ever running against a real server (a live test was refused by the agent's permission settings) and worked on its first real use, in the app.

A conformance report, [`project/CONFORMANCE.md`](../project/CONFORMANCE.md), now collects every package's pass counts: about 566,000 cases across HTML, CSS, JavaScript, text, URL and encoding, and networking.

### Night: overheating, and a change of approach

With eight agents compiling Swift and running test suites at once, the owner's laptop ran hot. Two causes: real work (eight builds and test runs on eight cores, the heaviest being test262 through the interpreter), and a repo-wide RuboCop run that was scanning every agent's copy of the repository. The RuboCop scan was fixed, the work was cut to four agents, then three, and the paused tasks were left with their work committed in their worktrees.

Two more lessons:

- **A permission prompt can get lost.** One agent waited about two hours on a permission prompt that had scrolled out of view in a busy orchestrating thread. Its finished work had already merged; it was stopped.
- **Driving a shared desktop is risky.** An agent checking the app sent one mouse click after a check showed another application in front, while the owner was using the machine. It may have landed in another window.

The owner decided that future parallel work runs as separate agent panels, one per task, rather than as background agents under one orchestrating thread, so that each task's prompts and output stay in its own place. These docs were written the same night, so that the state of the project can be read without scrolling through that thread.

## 2026-12-04

### Layout: positioning, whole paragraphs, and list markers

Issue 192 resumed and finished in three pull requests. Absolutely and fixed positioned boxes now leave normal flow: normal flow leaves a placeholder where each would have been, and a pass after layout puts each box in its containing block's fragment, which also gives Paint the right clips for free. Inline layout stopped breaking lines itself: each paragraph goes to Typesetting whole, so lines break by the Unicode rules, bidirectional text is reordered, and words keep their kerning; Layout keeps white space collapsing, line boxes, and vertical alignment. Outside list markers sit before the first line of their item. Every earlier layout case still passes with exact numbers; one changed only the order of two fragments.

### Networking: the rest of HTTP/1.1, and an HTTP cache

Issue 262 resumed from the two commits the overheated agent left and finished in five pull requests. Fetch's HTTP/1.1 client now reads responses incrementally under RFC 9112's framing rules, decodes `gzip`, `deflate`, and `br` with Apple's Compression framework (it has no Zstandard decoder, so `zstd` is not offered), streams bodies only as fast as they are read, and reuses connections, retrying an idempotent request once when a reused connection turns out to be closed. It runs over a small transport protocol, so everything above the socket is tested against recorded byte streams instead of the network. The HTTP cache is a new package, `HTTPCache`, behind a protocol in Fetch: the Fetch standard's cache modes stay in Fetch, RFC 9111 goes in the cache. The HTTP caching test suite is JavaScript, so its own JSON export is committed as data; 327 of the 387 tests a browser runs pass. The first full run hung: a huge `Age` made a conversion trap, and the test process sat there; ages are now clamped as the RFC says. The app does not give Fetch a cache yet.

### The JavaScript standard library (J-4)

Issue 272 resumed from uncommitted work and finished in seven pull requests. test262's `test/built-ins` joined the interpreter's ratchet first, at 6,550 passing runs, with a way to run one folder at a time on four threads so the laptop stays cool. Then JSHeap gained internal slots for built-in objects, including ephemerons and finalization cells the collector treats weakly, and the families landed one per pull request: wrappers with real internal slots, Boolean, Number, Symbol, String, and the errors; Object, Reflect, and the Function constructor; Array, Math, and JSON; the keyed collections and weak references; and RegExp on the engine's own matcher. Built-ins passing went from 6,550 to 22,314 and the language tests from 25,130 to 25,876, since the language tests lean on the library too. Promise, Proxy, Date, BigInt, and typed arrays are next.

### Text selection in the Swift engine (E-8)

Issue 291 landed in five pull requests, one per package. Layout's text fragments now say which offsets of their DOM text node they show and where the caret goes between their characters, taken from the shaped runs Typesetting already gives it, so nothing has to shape text a second time to hit test or highlight. The DOM gained boundary points, static ranges, and a selection value; Typesetting a public word finder; Paint a highlight behind selected text, as tall as each line. The Swift engine ties them together: click and drag, double- and triple-click, Shift, Select All, and Copy. The highlight is painted into the page itself, so each change paints the whole page again; incremental painting is a follow-up.

## 2026-12-07

### The Swift engine: linked stylesheets, font metrics, and resizing (292)

The Swift engine now fetches `<link rel=stylesheet>` and `@import` through Fetch, with the page as the referrer, and gives Style its text measurer, so `ex`, `ch`, and `line-height: normal` use real fonts; `render-page` reads linked stylesheets from beside the HTML file. CSSParser learned to decode a stylesheet's bytes. For slow resizing, measuring came first: on a 137 KB page, style took 5 ms and layout 158 ms, almost all of it shaping text in Typesetting, so skipping a restyle was not worth doing yet. Typesetting now keeps each paragraph's width-independent analysis, which brings a render at a new width from 194 ms to 125 ms. A restored tab renders once instead of twice, and the old layout stays put at the top left while a new one is made.

### The rendering engine's backlog, and images on the page (371)

The rendering track had almost no open tasks, though its gaps were large. Every "does not work yet" in these pages, every package's notes, and the closing comments of the finished tasks were turned into issues, about seventy, each under its component with the milestone it serves: flexbox, tables, grid, the decorations and effects CSS draws, web fonts, scripts through JavaScriptCore with their bindings and events, forms, and first steps for SVG, canvas, media, MathML, and accessibility.

Then images, in one pull request per package. The styled tree gained replaced content, an image's number and natural size, so Layout and Paint read everything from the tree and the decoded images go to Raster beside the display list. Layout sizes replaced elements by CSS 2's rules, Paint draws them into their content boxes, Style turns an `img`'s `width` and `height` into hints and marks it replaced, `render-page` reads images from files, and the Swift engine fetches them through Fetch before it shows the page. Showing the page before its images arrive is next.

## Where things stand

See [the system map](SYSTEM.md). Paused, with work committed in their worktrees or open pull requests: DOM operations (267) and web security (269).
