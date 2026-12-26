# Test pages share wptserve through sixteen slots

Every page `WPTTestharness` runs against wptserve takes one of sixteen slots first (`WPTPageSlots`).
With the `xhr/` files added, Swift Testing ran several hundred pages at once, wptserve answered some after `WPTServer`'s ten-second network timeout, and pages that pass alone failed: which ones depended on the load.
Rejected: a longer network timeout, which only moves the point where load decides the result, and makes a request that never gets an answer cost more.
Rejected: serializing the page suites, which would take far longer than sixteen at a time.

A page run again after an unexpected failure takes all sixteen slots, and waits in line like any other page, so pages that ask after it wait behind it and it runs with wptserve to itself (#3054).
Rerunning it at once, as before, ran it under the same load that failed it.
Rejected: rerunning failed pages after every other page finishes, which needs the ratchets of every suite to wait on each other.

Swift Testing's time limit on a parameterized test starts every case's clock at once, so a page's limit counts its wait for a slot, and under three builds at once the referrer-policy cases passed thirty minutes while waiting (#3054).
The page suites share `WPTPageSlots.suiteTimeLimit`, two hours, as a guard against a stuck run only: a page cannot hang on its own, since the harness runs it on a virtual clock and every fetch has a network timeout.
Rejected: a time limit per page measured from when it takes its slot, which only helps if a page stops when cancelled, and nothing checks that it does.
