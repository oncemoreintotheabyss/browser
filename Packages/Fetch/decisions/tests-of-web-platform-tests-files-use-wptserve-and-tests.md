# Tests of web-platform-tests' files use wptserve, and tests of Fetch's own steps use fixtures

A test that runs a web-platform-tests file, whole or ported, fetches from the run's wptserve, so the server's side is upstream's own.
Handlers were once ported to Swift one by one; they are gone, and no new one may be written (#1368).
`SecurityFeaturesNetwork` is the last stand-in: its tests also open WebSockets, which `script/wpt-server` does not serve yet (#2662).

A unit test of a step that decides something before a request is sent, or after its response arrives, uses `FixtureNetwork`, which reads this package's response files and records the requests.
Such a test asks what Fetch would send: to a host by name on its usual port (an HSTS upgrade, mixed content, the site a cookie is for), or that nothing is sent at all.
wptserve answers only for its own names, on ports picked for the run, where an upgrade from `http` to `https` never reaches a server.
`FixtureNetwork` copies no server's behavior, so there is nothing in it to disagree with wptserve.

Rejected: serving the fixture files from wptserve through an alias, which would give them wptserve's names and ports and lose the cases above.
Rejected: hand-built expectation tables in place of either, which would test their author's reading of the standard.
