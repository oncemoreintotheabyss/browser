# An async function runs on the caller's run loop until its first `await`, then on jobs

The call pushes an ordinary frame; `await` suspends it into a record of kind `asyncFunction` (a generator's slots and the promise) and returns the promise to the caller, and the record's await closures (`BuiltinClosure`s carrying the record) resume it in a nested run loop from a reaction job.
The promise is made directly rather than through NewPromiseCapability(%Promise%), which no script can observe.
Rejected: an async function as a generator driven by a Swift loop, which needs a driver object per call and a second resumption path.
