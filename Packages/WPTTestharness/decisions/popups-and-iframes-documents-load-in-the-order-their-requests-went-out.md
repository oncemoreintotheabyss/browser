# Popups' and iframes' documents load in the order their requests went out

`PageFrames` fetches a window's document with `PageFetches.fetchInRequestOrder`: every request goes out at once, but an answer is queued for the page's run only once the earlier ones' have been, whichever the network answered first (`AnswerOrder`).
Popups have one order and iframes another, so neither holds the other.
Browsers do not promise this order: it is here so that a page's result is the same on every run, not because a page may rely on it.
wpt's `fetch/metadata/window-open.https.sub.html` counts every popup's messages in each subtest's listener, so its result depended on which wptserve response came back first and it failed about half of the local CI runs that reach Fetch (#2460, #2905).
wpt's `xhr/send-content-type-string.htm` registers an unnamed subtest as each of its two iframes loads, so testharness.js numbers them by load order, and the one that fails had either name (#3957).
An iframe's answer waits for the earlier iframes' for at most two seconds of real time; then those that have not answered lose their place and load whenever they do answer, so a frame that is slow on purpose, or never answers, does not hold up the rest.
Only windows' documents are held: an inserted script and a `fetch()` still run when their answers come, since nothing measured depends on their order and holding them would hide real races.
Rejected: listing the subtests as expected failures or flakes, since that weakens the check instead of making the run deterministic.
Rejected: holding every fetch in request order, which would change how every other page runs for a few pages' sake.
