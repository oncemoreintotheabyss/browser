# CSP Embedded Enforcement departs from the draft where upstream's tests and CSP contradict it

(issue 1610), read at `w3c/webappsec-cspee` `index.src.html` on 2026-12-15.
The draft's intersection and subsumption algorithms are followed, with these changes, each one where upstream's tests (written against Chromium) and CSP Level 3's own matching agree against the draft's text:

- An empty source list allows nothing, like `'none'`; the draft's source list subsumption reads it as allowing everything, and its source list intersection returns `'none'` when nothing is in common.
- `*` does not stand for `data:` or `blob:` in `img-src` and `media-src`.
- In `script-src`, `'strict-dynamic'` also makes `'self'` ineffective; in `style-src`, a nonce or hash also makes `'unsafe-inline'` ineffective.
- Two expressions' schemes match when equal or when one is the other's insecure variant (`http` of `https`, `ws` of `wss`), not CSP's `ws` matching `http`, which is for a WebSocket URL.
- A wildcard host subsumes another that ends with it (`*.a.com` subsumes `*.b.a.com`), and a port is compared with its scheme's default, `80` on `http` subsuming `443` on `https`.
- A required policy of only `default-src` is checked for every directive that falls back to it; the draft skips `default-src` and would subsume anything.
- A required policy with no directive CSP knows (`plugin-types`, which CSP Level 3 removed, or a misspelled name) subsumes everything.
- `require-trusted-types-for` and `trusted-types`, which the draft does not cover, follow the tentative tests: an enforced returned policy must require Trusted Types for scripts, and the returned `trusted-types` together must allow exactly the required names.

Rejected: the draft's text alone, which blocks or loads the opposite of what browsers do in these cases.
