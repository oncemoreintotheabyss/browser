# HeadlessShell

Read the repo's root `AGENT.md` first. This file adds what is specific to this package.

## Scope

The command-line tool of plan component T2: a file or URL in, a dump out. It loads an HTML file, an `http`, `https`, or `file` URL, or standard input through `DocumentLoader` (which sniffs the encoding, decodes, and parses into the DOM through `DocumentParser`) and prints the tree, which is milestone E-1. A layout tree dump and PNG output belong here as the engine grows.

```sh
Packages/HeadlessShell/script/run page.html
Packages/HeadlessShell/script/run https://example.com/
Packages/HeadlessShell/script/run --format html5lib --scripting on page.html
echo '<tr><td>x' | Packages/HeadlessShell/script/run --fragment table
```

`script/run` builds the tool and runs it with its arguments passed through, from the caller's directory. `HeadlessShell --help` lists the options.

## Contract

Exposed: the `HeadlessShell` executable and its command line. Nothing is a library; nothing else should depend on this package.

Consumed: `DocumentLoader` (`response(for:)`, `document(from:isLocal:)`, `decode(_:isLocal:)`) from `DocumentLoader`, `DocumentTree` from `DocumentParser`, `DOMTree` reads from `DOM`, `Encoding` names from `TextEncoding`, and `WebURL`.

## Output formats

- `outline` (the default): an encoding line (`#encoding windows-1252 (tentative)`: the encoding's name in the Encoding Standard and the confidence the loader ended with), a heading line (`#document (no-quirks mode)`, or `#document-fragment (context: td)`), then one node per line, two spaces per level. Elements are start tags with their attributes in order, prefixed `svg:` or `math:` outside the HTML namespace. Text is quoted with backslash escapes (`\n`, `\t`, `\"`) so each node stays on one line. A `template`'s contents are under a `#content` line.
- `html5lib`: the html5lib tree-construction tests' format, exactly as `DocumentParser`'s conformance tests compare it.

## Tests

`Tests/Fixtures/` holds small HTML files and the recorded output for each set of options: `<name>.html` and `<name>.<options>.txt`. `TreeDumpTests` renders each and compares. To record a new one, run the tool on the fixture, read the output against the standard, and save it next to the input.

## Decisions

Newest first. What was chosen, what was rejected, and why.

- **A text file is still refused** (exit 65), though DocumentLoader can load one as a `pre` document (`loadsTextDocuments`) and the Swift engine's tabs do (issue 1093). The tool prints the tree an HTML parse builds; the `pre` document is the same few nodes for any text, which DocumentLoader's own tests cover, and refusing tells a caller who pointed it at a `.txt` file or a `text/plain` URL that it is not HTML. Rejected: turning the flag on.

- **Input goes through `DocumentLoader`.** Files and URLs are read or fetched with `response(for:)`; a document is parsed with `document(from:isLocal:)`, which sniffs the encoding, decodes, parses, and reparses if a `meta` changes a tentative encoding; a fragment is decoded with `decode(_:isLocal:)` and parsed into its context here. Files and standard input are local, so the loader detects UTF-8 in them; standard input's document URL is `about:blank`.
- **The encoding goes on a line of its own above the heading**, `#encoding <name> (<confidence>)`, so the existing heading line and the html5lib format stay as they were. The html5lib format has no place for it and prints none.
- **An argument is a URL when it parses as one and is `http`, `https`, or `file`, or contains `://`**; anything else is a path, so `notes:draft.html` is a file. `ftp://…` is then refused by the loader with a clear message instead of being looked for on disk.
- **The package keeps the plan's name, `HeadlessShell`.** It collides with nothing in Foundation, SwiftUI, or WebKit.
- **One executable target, tested through `@testable import`.** The parsing of options and the rendering are plain types the tests call; the `@main` type only reads input and writes output. Rejected: a separate library target for two small types, and tests that launch the built binary, which need the build path and are slower.
- **Options are parsed by hand.** Four options do not justify a third-party dependency (Swift Argument Parser), which the repo does not allow without an issue.
- **Scripting is off by default.** Scripts never run, so a page parsed with scripting on would show `<noscript>` as raw text while nothing replaced it. `--scripting on` is there to see what a scripting browser's parser builds.
- **Input was decoded as UTF-8 (no longer applies).** A UTF-8 byte order mark was dropped and malformed bytes became U+FFFD, until `DocumentLoader` existed to sniff the encoding.
- **A fragment's context element is made for the purpose** in an empty no-quirks HTML document, named as in the html5lib tests: `td`, `svg path`, `math mi`.
- **Exit statuses follow `sysexits.h`:** 64 for a usage error (and a URL scheme the loader cannot load), 65 for input that is not HTML, 66 for input that cannot be read, 69 for a network failure.
