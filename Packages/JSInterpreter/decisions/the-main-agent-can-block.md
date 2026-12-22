# The main agent can block

The runtime's agent has [[CanBlock]] true: `Atomics.wait` suspends it rather than throwing, as a shell's main thread does.
test262's cases flagged `CanBlockIsFalse` test the other choice, so they are support decisions in `Tests/SupportDecisions/` and do not run.
Rejected: [[CanBlock]] false, as a browser's main thread has, which would make every `Atomics.wait` on the one agent a TypeError and leave nothing of it to test.
