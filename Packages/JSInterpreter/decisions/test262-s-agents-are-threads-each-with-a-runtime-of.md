# test262's agents are threads each with a runtime of its own

`$262.agent.start` makes a `JSRuntime` on a new thread, as a worker would have its own heap and event loop; the only thing the agents share is a SharedArrayBuffer's `SharedDataBlock`.
`broadcast` sends the block, and each agent makes its own SharedArrayBuffer over it.
`Atomics.wait` suspends the agent's thread on the block's condition, so a wait with no timeout waits as the specification says, for ever if nothing notifies it.
Another agent's `waitAsync` waiter is marked notified in the block, and its own runtime fulfills the promise when its host next runs the timeout jobs, which the test host does every millisecond while a waiter waits.
Every wait in the test host between agents (start, broadcast, getReport) gives up after twenty seconds, so a failing test fails rather than hangs; an agent left suspended in `Atomics.wait` stays blocked on its thread until the process ends.
Rejected: agents as cooperative tasks on one thread, which cannot run `waitUntil`'s busy loop against an agent that must make progress at the same time.
Rejected: a queue of jobs one runtime posts into another, because nothing but the notify flag needs to cross threads.
