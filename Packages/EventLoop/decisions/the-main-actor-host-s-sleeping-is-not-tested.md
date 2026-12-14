# The main actor host's sleeping is not tested

Tests must not wait on real time, so they call `runReadyWork()` directly and check only answers that do not depend on how long the test takes.
`DeterministicHost` is the tested way to drive a loop through time.
