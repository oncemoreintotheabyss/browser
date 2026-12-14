# Assertions pass, and bodies run

A subtest's body may register more subtests (the `url` tests load their data in a `promise_test` and make one subtest per case), so bodies run; assertions pass so a body goes as far as it would in a browser that passes it.
