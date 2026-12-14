# Timeouts are waited for by the host, completed by the loop

"Run steps after a timeout" waits in parallel.
Here the loop keeps the pending timeouts, `runNextTask()` first completes every one that is due by now (which queues its task), and a host sleeps until `nextTimerDeadline`.
`DeterministicHost.advance(by:)` stops the clock at each deadline and runs what became due before going on, so a task queued by one timer's callback comes before a later timer's task, as it would in real time.
