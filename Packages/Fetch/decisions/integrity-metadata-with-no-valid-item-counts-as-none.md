# Integrity metadata with no valid item counts as none

(#2494) "Parse metadata" drops a hash expression whose value is empty or not base64 or base64url, as well as one whose algorithm is unknown, so `sha256`, `sha256-`, and `sha256-...` add nothing.
Metadata left with no valid hash and no Ed25519 key counts as no metadata: main fetch's integrity check does not run, so it does not fail an opaque response either.
This matches the browsers, not the SRI editor's draft (20 March 2026), whose "parse metadata" keeps a known algorithm whatever its value, and Fetch's main fetch, which fails an opaque response whenever `integrity` is not empty.
Evidence, wpt.fyi's aligned run at WPT 87cad1c4fe, `subresource-integrity/subresource-integrity.html`, Chrome 162 / Firefox 164a1 / Safari TP 259: every non-Base64 and malformed-integrity case loads in all three, for scripts and styles; same-origin "unknown algorithm only" loads in all three; the cross-origin no-cors "unknown algorithm only" case loads in Chrome and Safari and is blocked in Firefox.
Rejected: following the editor's draft, which blocks what all three engines load.
The upstream issue asking the spec to say so is drafted for the owner's approval (#2830).
