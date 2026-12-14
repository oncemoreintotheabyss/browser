# HeadlessShell

Read the repo's root `AGENT.md` first.
This file adds what is specific to this package.

## Scope

The command-line tool of plan component T2: a file or URL in, a dump out.
It loads an HTML file, an `http`, `https`, or `file` URL, or standard input through `DocumentLoader` (which sniffs the encoding, decodes, and parses into the DOM through `DocumentParser`) and prints the tree, which is milestone E-1.
A layout tree dump and PNG output belong here as the engine grows.

```sh
Packages/HeadlessShell/script/run page.html
Packages/HeadlessShell/script/run https://example.com/
Packages/HeadlessShell/script/run --format html5lib --scripting on page.html
echo '<tr><td>x' | Packages/HeadlessShell/script/run --fragment table
```

`script/run` builds the tool and runs it with its arguments passed through, from the caller's directory.
`HeadlessShell --help` lists the options.

## Contract

Exposed: the `HeadlessShell` executable and its command line.
Nothing is a library; nothing else should depend on this package.

Consumed: `DocumentLoader` (`response(for:)`, `document(from:isLocal:)`, `decode(_:isLocal:)`) from `DocumentLoader`, `DocumentTree` from `DocumentParser`, `DOMTree` reads from `DOM`, `Encoding` names from `TextEncoding`, and `WebURL`.

## Output formats

- `outline` (the default): an encoding line (`#encoding windows-1252 (tentative)`: the encoding's name in the Encoding Standard and the confidence the loader ended with), a heading line (`#document (no-quirks mode)`, or `#document-fragment (context: td)`), then one node per line, two spaces per level.
  Elements are start tags with their attributes in order, prefixed `svg:` or `math:` outside the HTML namespace.
  Text is quoted with backslash escapes (`\n`, `\t`, `\"`) so each node stays on one line.
  A `template`'s contents are under a `#content` line.
- `html5lib`: the html5lib tree-construction tests' format, exactly as `DocumentParser`'s conformance tests compare it.

## Tests

`Tests/Fixtures/` holds small HTML files and the recorded output for each set of options: `<name>.html` and `<name>.<options>.txt`.
`TreeDumpTests` renders each and compares.
To record a new one, run the tool on the fixture, read the output against the standard, and save it next to the input.

## Decisions

Each decision is its own file in `decisions/`, added with `script/decision-add "Title"`: what was chosen, what was rejected, and why.
