# test262's `intl402` runs under the ratchet before Intl exists

`intl402` runs like the other folders, with an expected-failure list per directory, although nearly every run fails until Intl is built.
It costs about 35 seconds at four threads, and passes what already works: Temporal in the ISO 8601 calendar, and tests that need no Intl object.
Rejected: counting it without running it, as before Temporal existed, which reported no passes and would have hidden each Intl change from the conformance site until the folder was switched over.
`annexB` runs (about 7 seconds) under the ratchet like the other folders.
