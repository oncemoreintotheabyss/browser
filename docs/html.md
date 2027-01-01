# HTML and the DOM

From bytes to a node tree. Packages: `DocumentLoader`, `TextEncoding`, `HTMLParser`, `DOM`, `HTMLElements`, `DocumentParser`, `HeadlessShell`, `PageScripts`, `ScriptEngineInterface`, `JavaScriptCoreEngine`. Back to [the system map](SYSTEM.md).

## What works

- **Encoding.** `DocumentLoader` follows the HTML standard's encoding sniffing: byte order mark, the transport's `charset`, the `<meta charset>` prescan of the first 1024 bytes, a same-origin parent document's encoding for a frame, and a reparse when a later `<meta>` in `head` contradicts a tentative guess (as WebKit and Blink do, not anywhere in the document as the standard says). `TextEncoding` has a decoder and an encoder for every encoding in the WHATWG Encoding standard (the standard gives replacement and UTF-16 no encoder), with the "encode" and "encode or fail" hooks that URLs and form submission use.
- **Tokenizing.** `HTMLParser`'s tokenizer implements every state of the standard, including character references with the full named entity table and parse errors with positions. The standard now tokenizes `<?target data?>` as a processing instruction, and so does this one.
- **Tree building.** Every insertion mode, the adoption agency algorithm, foster parenting, templates, SVG and MathML foreign content, and fragment parsing. The tree builder emits events (create element, insert, append text, and so on) rather than building nodes, so the parser does not depend on the DOM.
- **The DOM.** `DOMTree` holds every node as a fixed-size row in one array, addressed by a `NodeID`. It has the standard's mutation algorithms, traversal, lookup by `id` (indexed), tag name, and class, template contents, a change log that style and layout can read, and reclaiming of nodes nothing refers to. Every element's attributes live in one array the tree owns. `Attr` nodes, `isEqualNode`, the namespace lookups, the `CharacterData` offset methods (in UTF-16 code units), `splitText`, `toggleAttribute`, `insertAdjacentElement`, and the `ParentNode` and `ChildNode` methods that take lists are all there; `matches` and `closest` take a selector the caller supplies, so the DOM does not depend on the selector engine. Boundary points, static ranges, and a selection are plain values, which the Swift engine's text selection uses. A document's URL and encoding are kept as strings, so the DOM does not depend on the URL parser, and its origin as a tuple origin's serialization or an opaque origin's identity, so same-origin checks are a comparison. The origin's domain, which `document.domain` will set, sits beside it for "same origin-domain"; the setter itself is not there yet.
- **Putting it together.** `DocumentParser` applies the parser's events to a `DOMTree` and serializes HTML back out. `HeadlessShell` prints the tree of a file or URL.
- **HTML elements.** `HTMLElements` holds element behaviour that is rules over the tree and URLs: `<a>` and `<area>`'s URL attributes (`href`, `host`, `pathname`, and the rest, with their setters), resolved against the document base URL from `<base>`.
- **Scripts.** The parser pauses after each `</script>` for a handler. `PageScripts` decides which `script` elements run (classic ones, by `type` and `language`, not `nomodule`) and runs inline and blocking scripts there, then `defer` and `async` ones after parsing, in a realm from `ScriptEngineInterface`; the Swift engine uses JavaScriptCore (`JavaScriptCoreEngine`), and logs uncaught exceptions with their line in the document. External scripts are fetched before the parse that runs them. In the Swift engine, scripts have the document as far as it is parsed: they find, make, and change elements, set `element.style`, and read `getComputedStyle()`, and the page is shown as they leave it. A page's Content Security Policy decides which of its inline scripts and `onclick` attributes run.

## Conformance

These suites run:

- html5lib tokenizer tests.
- Tree construction (`html/syntax/parsing`), through the real DOM.
- WPT fragment parsing pages (`innerHTML`), through the real DOM.
- html5lib encoding prescan.
- WPT encoding-sniffing pages.
- WPT URL tests through `<a>` and `<area>`.

How many pass is on the conformance site's [HTML page](https://oncemoreintotheabyss.github.io/spec/html/), and for encodings and URLs its [Encoding page](https://oncemoreintotheabyss.github.io/spec/encoding/) and [URL page](https://oncemoreintotheabyss.github.io/spec/url/).

The tokenizer failures look like mistakes in the upstream data. Input with lone surrogates, as a script's string can have, goes through the tokenizer's UTF-16 entry point, which reports each one and tokenizes it as U+FFFD. The tree-construction failures need a script to run during parsing.

## What does not work yet

- In the Swift engine, a page's scripts run only while it is parsed. There are no timers (#2693), no `DOMContentLoaded` or `load` (#2695), and no mouse or keyboard events (#2696, #2697), so code that waits for one never runs: menus do not open, and a page a framework builds after `DOMContentLoaded` stays empty. There is no `fetch()` or `URL` (#1450) and no `document.cookie` (#2977), scripts inserted by scripts do not run (#4042), `document.title` cannot be set (#4041), and `getComputedStyle()` does not see linked stylesheets (#4018). A script that never ends freezes the app (#4019).
- No module scripts (#473) or `document.write` (#424), which the scripted parsing tests need.
- Input is parsed whole, not as it arrives from the network.
- No XML documents. Plain-text documents (a `pre` holding the text) load when a caller asks for them, as the Swift engine's tabs do; a style sheet in their `head` wraps long lines, and `HeadlessShell` still refuses them.
- DOM events, live ranges (ranges that follow changes to the tree), shadow trees, live collections, and node iterators.
- An offset that splits a surrogate pair leaves U+FFFD where the half was, because a Swift `String` cannot hold a lone surrogate.

## Decisions worth knowing

- **Arena storage for the DOM.** Chosen by benchmarking four designs on a million nodes: the arena was the smallest (28 bytes per node) and the fastest to build, match, and tear down. Class graphs managed by reference counting were 2 to 7 times slower.
- **`DOMTree` is a value.** A copy is a snapshot that another thread can read. The price is two documented hazards in how callers must hold it.
- **Stale node references stop the program.** A `NodeID` carries a generation, so reading a reclaimed node is caught instead of silently reading whatever reused its row.
- **The default encoding is windows-1252**, the standard's default for locales without a specific one. UTF-8 is detected only for local files.

## Read more

- `Packages/HTMLParser/AGENT.md`, `Packages/DOM/AGENT.md`, `Packages/HTMLElements/AGENT.md`, `Packages/DocumentParser/AGENT.md`, `Packages/DocumentLoader/AGENT.md`, `Packages/TextEncoding/AGENT.md`
- Issues 10, 140, 16, 194, 172, 14, 195
