# A harness page keeps wptserve's usual ports; `UsualPortsNetwork` moves them

(#1466, #4215).
`TestharnessPage` gives a page `http://web-platform.test:8000`, while each test run's wptserve listens on ports of its own, so the network under `Fetcher` moves 8000, 8001, 8443, 8444, and 9000 to the run's ports as a request goes out, and back in the URLs the server builds (`Location`, `Access-Control-Allow-Origin`).
Neither the page nor `Fetcher` sees the run's ports, so a policy that names a port matches the requests to it.
Rejected: giving `TestharnessPage` an origin, a contract change that would not help the pages that read ports from `get-host-info.sub.js`, which nothing serves with its substitutions yet.
Rejected: moving the port above `Fetcher`, as `WPTPageFetcher` first did: the headers that carry an origin had to be moved back, and no policy that named a port could match.
