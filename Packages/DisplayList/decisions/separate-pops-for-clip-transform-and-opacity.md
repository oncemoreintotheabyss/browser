# Separate pops for clip, transform, and opacity

Three pop commands, not one.
A reader of a dumped list, or a test, can see which push a pop was meant to close, and a mismatch is detectable.
A consumer may still implement all three with one stack, and the contract says what it does with a malformed list (see Contract) so that no consumer needs to trap.
