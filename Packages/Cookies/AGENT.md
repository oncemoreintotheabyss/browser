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

- The spec is draft-ietf-httpbis-rfc6265bis-22, the latest revision on the IETF datatracker on 2026-12-03, which has not yet been published as an RFC. Moving to a later revision or the RFC means re-reading sections 5.1 to 5.8 against the code, which cites them.
- Dates are computed with integer civil-date arithmetic in UTC (`CivilDate`), not `Calendar`: the algorithm needs exact rejection of days a month does not have and years before 1601, and integer arithmetic has no locale or time zone to get wrong.
