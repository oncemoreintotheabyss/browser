# Changelog

Newest first: add new entries at the top of their section.

## Unreleased

- Added `response(for:)` to fetch or read a URL's bytes without parsing them, and `decode(_:isLocal:)` to decode an HTML response without parsing it.
- Ran web-platform-tests' encoding sniffing pages: the `html/syntax/charset` reftests, the `html/syntax/xmldecl` pages, and hand-ported scripted tests from `encoding/`, `html/syntax/charset/`, and `html/syntax/parsing-html-fragments/`.
- Loaded HTML documents from `file`, `http`, and `https` URLs through a replaceable transport, returning the document with its final URL, MIME type, encoding, and confidence, and parsing again when a `meta` changes a tentative encoding.
- Parsed and serialized MIME types, and extracted one from `Content-Type` headers as Fetch does, run against web-platform-tests' MIME type data.
- Added the encoding sniffing algorithm: byte order mark, transport `charset`, the `<meta>` prescan with "get an XML encoding", optional UTF-8 detection, and a windows-1252 default; run against html5lib-tests' encoding tests.
- Generated the DocumentLoader package.
