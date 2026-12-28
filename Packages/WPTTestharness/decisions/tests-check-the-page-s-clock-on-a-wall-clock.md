# Tests check the page's clock on a wall clock they move

A test may give a page's run a `PageWallClock` (#3700): the page's `Date.now()` reads it in place of the engine's, and the run times its waits for the network on it.
The test's fetcher moves it on as a slow network would take time, so a page can check its clock to the millisecond, and the time its scripts take on a loaded machine does not show.
Rejected: a real-time bound on a real slow fetch, which failed whenever the machine's load made the page's own scripts take longer than the bound (#2190, #2254, #3700).
Rejected: a longer real wait with the same bound, which only makes such a failure rarer and every run slower.
The run's yield for an answer after a timer fires, with a fetch waiting, is timed as a wait for the network too: it is one, and a controlled clock moved during it would otherwise show on the page.
The clock is an internal initializer's argument, for this package's tests only; callers in other packages run on the real clock.
