# sendBeacon returns false for a URL the page blocks as mixed content

`navigator.sendBeacon()` asks the page's `ResourceFetching.blocksAsMixedContent(_:)` before it queues the beacon, and returns false, sending nothing, when the page would block the URL.
The Beacon standard returns false only when the body is over the keepalive quota; a blocked beacon would fail later, inside Fetch, where no script sees it.
Chromium checks mixed content first and returns false, and the WPT beacon referrer tests accept that (`mayBeBlockedAsMixedContent` in `beacon/headers/header-referrer.js`); returning true leaves them waiting for a request that never arrives.
Rejected: returning true and letting Fetch block the request, as the standard reads, since then the tests time out.
