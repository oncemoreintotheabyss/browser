# A wait no timeout ends throws a TypeError

The runtime has one agent, so nothing can notify `Atomics.wait` or change the value it waits on.
A wait that finds the value it expects sleeps for its timeout and returns "timed-out".
With an infinite timeout (undefined, NaN, or +∞) it would sleep forever, so it throws a TypeError instead, as DoWait does for an agent that cannot suspend.
Rejected: sleeping forever as the specification says, which hangs the host and the test run with it.
Revisit when there are other agents (#870).
