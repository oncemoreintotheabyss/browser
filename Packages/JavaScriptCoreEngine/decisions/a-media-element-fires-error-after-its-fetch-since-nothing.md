# A media element fires error after its fetch, since nothing plays media yet

(#2479.)
A `video` or `audio` element fetches its `src` as a browser does, so the request's headers are right, and then takes every resource as one it cannot render: the dedicated media source failure steps fire `error`, as a browser does for a format it does not support.
The fetch is answered whole; no `Range` header is sent, which the standard leaves to the user agent.
Rejected: firing `error` without fetching, which sends no request for Fetch Metadata's `element-video` and `element-audio` pages to check.
Rejected: waiting for media playback (#436), which would leave those pages unrun for no gain in what they check.
