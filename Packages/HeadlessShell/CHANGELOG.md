# Changelog

Newest first: add new entries at the top of their section.

## Unreleased

- Loaded input through `DocumentLoader`: files and standard input are decoded with the encoding sniffing algorithm instead of as UTF-8, `http`, `https`, and `file` URLs are accepted, and the outline starts with an `#encoding` line giving the encoding and its confidence.
- Added `script/run`, which builds the tool and passes its arguments through.
- Printed the DOM tree of an HTML file or standard input, as an outline or in the html5lib format, with options for fragment parsing and the scripting flag.
- Generated the HeadlessShell package.
