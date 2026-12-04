# Cookies

Read the repo's root `AGENT.md` first. This file adds what is specific to this package.

## Scope

HTTP cookies as the current cookie draft defines them: [draft-ietf-httpbis-rfc6265bis-22](https://datatracker.ietf.org/doc/draft-ietf-httpbis-rfc6265bis/22/) (December 2025), the revision that obsoletes RFC 6265. Section numbers in this package refer to that revision. This is component P3 in `project/PLAN.md`.

In scope: parsing a `Set-Cookie` header (5.6) with its dates (5.1.1), the storage model (5.7), and the retrieval algorithm that builds the `Cookie` header (5.8).

Not in scope: deciding a request's same-site status from documents and workers (5.2; the caller knows its documents), `document.cookie` itself (HTML), cookie partitioning (CHIPS), and the user's cookie policy.

## Contract

Filled in as the public API lands.

## Conformance

Filled in as the conformance tests land.

## Decisions

Newest first. What was chosen, what was rejected, and why.

- The Public Suffix List is Mozilla's `public_suffix_list.dat`, committed unchanged in `Sources/Cookies/Resources/` and read once, lazily, through `Bundle.module` (`PublicSuffixList.bundled`). `script/update-public-suffix-list` (Ruby) copies it from a pinned commit of [publicsuffix/list](https://github.com/publicsuffix/list), checking that its section markers are there; to update, change `COMMIT` in that script and the matching commit in `script/bootstrap`, run it, run `script/cibuild`, and commit both. Rules in Unicode are converted to ASCII through `WebURL`'s host parser when the list is read, so they compare with hosts as URLs hold them; doing it at load (a few hundred rules) keeps the committed file byte-identical to upstream and needs no Punycode in Ruby. The ICANN and private sections are both used, as browsers do for cookies. The file is MPL 2.0 and keeps its license header; it is data read at run time, unmodified. Rejected: generating Swift source from the list (16,000 lines, against the 400-line file limit, and a diff nobody can review), fetching the list at run time (a network dependency at launch and in tests), and Apple API (there is no public one).
- The list's own `tests/tests.txt` is fetched by `script/bootstrap` at the same commit and run under the ratchet. Its inputs are domain names as typed, so the test turns each into a URL's host first; `null` and a leading dot, which no host has, count as having no registrable domain.

- `Partitioned` is not parsed. Revision 22 of the draft does not define it (it mentions partitioning only as something some user agents do, in 7.1); it lives in the separate CHIPS draft. An unknown attribute is ignored (5.6 step 7), which is what this package does with it until partitioning is taken on.
- Cookie text is bytes, and the public API carries it as `String`s whose code points are the bytes (U+0000 to U+00FF), the same isomorphic form `Fetch` uses for header values. Every length in the draft is in octets, every comparison is bytewise, and a `Cookie` header must give back exactly the bytes a server sent, including bytes that are not UTF-8. A `Set-Cookie` string holding a code point above U+00FF is not a byte string and is ignored. Callers with UTF-8 text (`document.cookie`) encode it to UTF-8 and isomorphic-decode it first, as HTML says. Rejected: `[UInt8]` in the API (every caller converting), and UTF-8 `String`s (lossy for non-UTF-8 bytes, and the octet counts would need re-encoding).
- The lifetime limit is the recommended 400 days (5.5), applied to `Expires` and `Max-Age` as they are parsed. A non-positive `Max-Age` and anything "earliest representable" is `Date.distantPast`; a session cookie's expiry-time is `Date.distantFuture`.

- The spec is draft-ietf-httpbis-rfc6265bis-22, the latest revision on the IETF datatracker on 2026-12-03, which has not yet been published as an RFC. Moving to a later revision or the RFC means re-reading sections 5.1 to 5.8 against the code, which cites them.
- Dates are computed with integer civil-date arithmetic in UTC (`CivilDate`), not `Calendar`: the algorithm needs exact rejection of days a month does not have and years before 1601, and integer arithmetic has no locale or time zone to get wrong.
