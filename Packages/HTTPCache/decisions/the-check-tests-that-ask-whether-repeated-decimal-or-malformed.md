# The `check` tests that ask whether repeated, decimal, or malformed `max-age` is still used are upstream errata

Section 4.2.1 lets a cache use the first of repeated directives, which this one does, or treat the response as stale; it encourages treating a response with an invalid one as stale, which this one does too.
The tests that want the later of two `max-age` directives, or a decimal or malformed one, used are in `Tests/UpstreamErrata/cache-tests/cc-parse.json`, checked against the answer section 4.2.1 gives.
Rejected: leaving them as expected failures, which says we are behind when the spec is on our side.
