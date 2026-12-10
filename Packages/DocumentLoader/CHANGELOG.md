# Changelog

Newest first: add new entries at the top of their section.

## Unreleased

- The DocumentLoader conformance rows count their whole wpt folders, with the files not run yet.
- Reported upstream totals for the html5lib encoding tests, counting encoding/scripted/tests1.dat as not run yet.
- Transports can hand a response's body over as it arrives: fetchStreaming(_:) and TransportStream.
- TransportResponse carries the Content-Disposition header.
- The conformance ratchet reports to the repo's conformance report.
- Replaced the transport with Fetch: `FetchTransport` is the default, `file`, `about:blank`, and `data:` URLs come from Fetch's scheme fetch, redirects follow the Fetch standard, `nosniff` reaches MIME sniffing, and network failures throw Fetch's `NetworkError` with a kind. `URLSessionTransport` remains for callers that name it.
- Sniffed responses as the MIME Sniffing Standard says for a browsing context: a loaded file or response without a usable type is HTML only when its bytes look like HTML (`response(for:)` reports the computed type), and an old Apache `text/plain` is never HTML. A response built by a caller with no `Content-Type` at all is still HTML.
- Moved `MIMEType` to the new `MIMESniffing` package; `DocumentLoader.MIMEType` is an alias of it, so callers keep compiling.
- Added `response(for:)` to fetch or read a URL's bytes without parsing them, and `decode(_:isLocal:)` to decode an HTML response without parsing it.
- Ran web-platform-tests' encoding sniffing pages: the `html/syntax/charset` reftests, the `html/syntax/xmldecl` pages, and hand-ported scripted tests from `encoding/`, `html/syntax/charset/`, and `html/syntax/parsing-html-fragments/`.
- Loaded HTML documents from `file`, `http`, and `https` URLs through a replaceable transport, returning the document with its final URL, MIME type, encoding, and confidence, and parsing again when a `meta` changes a tentative encoding.
- Parsed and serialized MIME types, and extracted one from `Content-Type` headers as Fetch does, run against web-platform-tests' MIME type data.
- Added the encoding sniffing algorithm: byte order mark, transport `charset`, the `<meta>` prescan with "get an XML encoding", optional UTF-8 detection, and a windows-1252 default; run against html5lib-tests' encoding tests.
- Generated the DocumentLoader package.
