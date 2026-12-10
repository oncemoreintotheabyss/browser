# Changelog

Newest first: add new entries at the top of their section.

## Unreleased

- The WebSecurity mixed-content and upgrade-insecure-requests rows count their whole wpt directories, with the files not run yet.
- Report structured-field-tests with their upstream totals: every file of the suite is run.
- Added Permissions Policy: the Permissions-Policy header on the structured field parser, the allow attribute, the feature registry as data, inherited policies, and is feature enabled in document for origin.
- Added HSTS (RFC 6797): Strict-Transport-Security parsing, Known HSTS Hosts in memory or on SQLite with a clock passed in, includeSubDomains, URL upgrades, and a seam for a preload list.
- Added Secure Contexts, Mixed Content, and Upgrade Insecure Requests: potentially trustworthy origins and URLs, secure contexts, mixed content upgrades and blocking, and the insecure requests policy, with web-platform-tests' mixed-content and upgrade-insecure-requests expectations.
- Added Content Security Policy Level 3: parsing from headers and `<meta>`, source lists, the request, response, inline, navigation, frame-ancestors, base-uri, and eval checks, and violations as data.
- Structured Field Values for HTTP (RFC 9651): parsing and serializing lists, dictionaries, and items, run against the httpwg structured-field-tests corpus.
- Generated the WebSecurity package.
