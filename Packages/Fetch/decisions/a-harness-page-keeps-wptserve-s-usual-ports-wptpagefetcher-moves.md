# A harness page keeps wptserve's usual ports; `WPTPageFetcher` moves them

(#1466).
`TestharnessPage` gives a page `http://web-platform.test:8000`, while each test run's wptserve listens on ports of its own, so the fetcher moves 8000, 8001, 8443, 8444, and 9000 to the run's ports on the way out (the request's URL, referrer, origin, and client) and back on the way in (the response's URL list).
The page never sees the run's ports.
Rejected: giving `TestharnessPage` an origin, a contract change that would not help the pages that read ports from `get-host-info.sub.js`, which nothing serves with its substitutions yet.
