# The runtime queues promise jobs; the host takes them

A job is an object with internal slots of kind `promiseJob`, held by a persistent root until it runs, so the queue survives collections and the EventLoop's `ScriptEngine.Job` can be a `PromiseJob` handle.
The glue moves jobs into the HTML microtask queue with `takePendingJobs()` after each call into script, which keeps their order among `queueMicrotask` callbacks.
Rejected: a host callback per enqueue, which would have to reach the event loop's context while the runtime is borrowed `inout`.
A job's steps count toward `stepLimit` with the script's, so a promise loop with no end stops too.
