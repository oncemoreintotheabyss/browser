# "Remove excess cookies" runs after every stored cookie, with limits of 180 cookies per domain and 3000 in all (`CookieStoreLimits`, Chrome's and Firefox's per-domain number; the draft gives 50 and 3000 as examples)

It removes exactly the excess, in the draft's priority order, oldest last-access-time first, ties broken by creation-time.
Rejected: Chrome's purge down to a lower mark (an optimization, not behavior the draft asks for).
