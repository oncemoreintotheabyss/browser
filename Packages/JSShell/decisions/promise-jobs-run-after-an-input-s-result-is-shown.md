# Promise jobs run after an input's result is shown

Chosen: `Shell.evaluate(_:)` returns the input's outcome without running jobs, and the REPL and script runner call `Shell.runPendingJobs()` after showing it (#1183).
So a REPL shows the value of `Promise.resolve(1).then(print); 2` first and then prints `1`, the order a browser console shows them in.
Jobs run after an input that threw too, as a host's microtask checkpoint runs after every script.
A job's uncaught exception is written to the output by JSInterpreter and the next job runs; only what stops the jobs (the step limit) is shown as `Uncaught`, and a script file then exits 1.
Rejected: running the jobs inside `evaluate(_:)`, which would print their output before the input's result.
