# Changelog

Newest first: add new entries at the top of their section.

## Unreleased

- Added the RCDATA, RAWTEXT, and script data end tag states, and the script data escape states.
- Added the comment, DOCTYPE, and processing instruction states.
- Added the tag and attribute states: start tags, end tags, attributes, and their parse errors.
- Added the html5lib-tests tokenizer conformance ratchet, with one expected-failures list per upstream test file.
- Added `HTMLTokenizer` with the text states: data, RCDATA, RAWTEXT, script data, PLAINTEXT, and CDATA section. Markup and character references are not tokenized yet.
- Added the token types: `HTMLToken`, `HTMLAttribute`, `HTMLDoctype`, `HTMLParseError`, `HTMLParseErrorCode`, and `HTMLTokenizerState`.
- Generated the HTMLParser package.
