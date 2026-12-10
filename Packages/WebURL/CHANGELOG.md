# Changelog

Newest first: add new entries at the top of their section.

## Unreleased

- The wpt url conformance row now counts the whole url directory: test files not run yet are reported with their subtests.
- The conformance ratchet writes its counts, one result per upstream file, for the repo's conformance report.
- Added a round-trip check: every URL the conformance suite produces serializes to a string that parses back to the same URL.
- Added the WPT IDNA files (`toascii.json`, `IdnaTestV2.json`, `IdnaTestV2-removed.json`) and `urltestdata-javascript-only.json` to the conformance ratchet.
- Added the setters of the `URL` interface as settable properties of `WebURL.Attributes`, checked against WPT `setters_tests.json`.
- Added `WebURL.Origin` and `WebURL.origin`, checked against the `origin` values of WPT `urltestdata.json`.
- Added `WebURL`: the standard's basic URL parser with base URLs, the URL serializer, and the string attributes of the `URL` interface, checked against WPT `urltestdata.json`.
- Added host parsing and serialization: domains with IDNA through the system ICU, IPv4, IPv6, opaque hosts, and the empty host, as `WebURL.Host`.
- Added a conformance ratchet: one expected-failures file per upstream test file, checked in both directions.
- Added the percent-encode sets, UTF-8 percent-encoding, and percent-decoding, checked against WPT `percent-encoding.json`.
- Measured Foundation's `URL` and `URLComponents` against WPT `urltestdata.json` and recorded the result in `AGENT.md`.
- Pinned the web-platform-tests `url` folder as the conformance suite.
- Generated the WebURL package.
