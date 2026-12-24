# Popups' documents load in the order their requests went out

`PageFrames` fetches an auxiliary window's document with `PageFetches.fetchInRequestOrder`: its answer is queued for the page's run only once every earlier popup navigation's answer has been queued, whichever the network answered first.
wpt's `fetch/metadata/window-open.https.sub.html` counts every popup's messages in each subtest's listener, so its result depended on which wptserve response came back first and it failed about half of the local CI runs that reach Fetch (#2460, #2905).
In request order, the popups opened first always post first, as they do in a browser where the documents arrive in order.
Only popups are held: an iframe's document, an inserted script, and a `fetch()` still run when their answers come, since nothing measured depends on their order and holding them would hide real races.
Rejected: listing the subtest as an expected failure or a flake, since that weakens the check instead of making the run deterministic.
Rejected: holding every fetch in request order, which would change how every other page runs for one page's sake.
