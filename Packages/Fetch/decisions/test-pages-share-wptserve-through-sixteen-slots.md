# Test pages share wptserve through sixteen slots

Every page `WPTTestharness` runs against wptserve takes one of sixteen slots first (`WPTPageSlots`).
With the `xhr/` files added, Swift Testing ran several hundred pages at once, wptserve answered some after `WPTServer`'s ten-second network timeout, and pages that pass alone failed: which ones depended on the load.
Rejected: a longer network timeout, which only moves the point where load decides the result, and makes a request that never gets an answer cost more.
Rejected: serializing the page suites, which would take far longer than sixteen at a time.
