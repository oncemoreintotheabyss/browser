# Changelog

Do not edit by hand. Add an entry with `script/changelog-add` from this folder; `script/changelog-collect` moves entries here, newest first.

## Unreleased

- Report cache-tests with upstream totals: every test the suite has for a browser's cache is run.
- HTTPCache completes a stored part with the 206 for the rest, and stores the whole. cache-tests 345 of 387.
- HTTPCache marks stored responses within stale-while-revalidate, which Fetch serves while revalidating them. cache-tests 344 of 387.
- HTTPCache keeps stored responses per network partition key, so one top-level site cannot read another's cache.
- HTTPCache: the disk store has a size limit; 206 responses are stored and single ranges answered from the cache; a 200 to HEAD freshens a stored response; stale-if-error covers 5xx responses. cache-tests 339 of 387.
- Ported http-tests/cache-tests as data: 327 of the 387 tests a browser's cache runs pass, through Fetch against a port of the suite's server, with a ratchet per suite file.
- Added the package: a private HTTP cache per RFC 9111 for Fetch, storing, freshening, Vary, freshness and age, validation, and invalidation, over a memory or disk store with a clock passed in.
- Generated the HTTPCache package.
