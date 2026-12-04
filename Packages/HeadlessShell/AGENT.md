# HeadlessShell

Read the repo's root `AGENT.md` first. This file adds what is specific to this package.

## Scope

The command-line tool of plan component T2: a file in, a dump out. Today it parses an HTML file (or standard input) into the DOM through `DocumentParser` and prints the tree, which is milestone E-1. A layout tree dump, PNG output, and URLs as input belong here as the engine grows.

```sh
Packages/HeadlessShell/script/run page.html
Packages/HeadlessShell/script/run --format html5lib --scripting on page.html
echo '<tr><td>x' | Packages/HeadlessShell/script/run --fragment table
```

`script/run` builds the tool and runs it with its arguments passed through, from the caller's directory. `HeadlessShell --help` lists the options.

## Contract

Exposed: the `HeadlessShell` executable and its command line. Nothing is a library; nothing else should depend on this package.

Consumed: `DocumentTree` from `DocumentParser`, and `DOMTree` reads from `DOM`.

## Output formats

- `outline` (the default): a heading line (`#document (no-quirks mode)`, or `#document-fragment (context: td)`), then one node per line, two spaces per level. Elements are start tags with their attributes in order, prefixed `svg:` or `math:` outside the HTML namespace. Text is quoted with backslash escapes (`\n`, `\t`, `\"`) so each node stays on one line. A `template`'s contents are under a `#content` line.
- `html5lib`: the html5lib tree-construction tests' format, exactly as `DocumentParser`'s conformance tests compare it.

## Tests

`Tests/Fixtures/` holds small HTML files and the recorded output for each set of options: `<name>.html` and `<name>.<options>.txt`. `TreeDumpTests` renders each and compares. To record a new one, run the tool on the fixture, read the output against the standard, and save it next to the input.

## Decisions

Newest first. What was chosen, what was rejected, and why.

- **The package keeps the plan's name, `HeadlessShell`.** It collides with nothing in Foundation, SwiftUI, or WebKit.
- **One executable target, tested through `@testable import`.** The parsing of options and the rendering are plain types the tests call; the `@main` type only reads input and writes output. Rejected: a separate library target for two small types, and tests that launch the built binary, which need the build path and are slower.
- **Options are parsed by hand.** Four options do not justify a third-party dependency (Swift Argument Parser), which the repo does not allow without an issue.
- **Scripting is off by default.** Scripts never run, so a page parsed with scripting on would show `<noscript>` as raw text while nothing replaced it. `--scripting on` is there to see what a scripting browser's parser builds.
- **Input is decoded as UTF-8.** A UTF-8 byte order mark is dropped and malformed bytes become U+FFFD. The encoding sniffing algorithm (BOM, `<meta charset>` prescan, then the `TextEncoding` package's decoders) belongs to a loader that does not exist yet; when it does, this tool should call it instead.
- **A fragment's context element is made for the purpose** in an empty no-quirks HTML document, named as in the html5lib tests: `td`, `svg path`, `math mi`.
- **Exit statuses follow `sysexits.h`:** 64 for a usage error, 66 for input that cannot be read.
