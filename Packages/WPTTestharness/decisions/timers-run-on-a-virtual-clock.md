# Timers run on a virtual clock

`VirtualTimers` fires due timers in order of their deadlines and jumps the clock to the next one, so a page that waits costs nothing and runs the same every time; the harness's own timeout fires in the same time, so a subtest that never ends times out.
Rejected: `EventLoop`'s `DeterministicHost`, which gives timers to the engine only while the loop runs it, so a script run from the parser could not start one.
