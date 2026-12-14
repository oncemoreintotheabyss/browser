# The `check` tests that ask whether repeated, decimal, or malformed `max-age` is still used are left failing

section 4.2.1 lets a cache treat such a response as stale, which this one does, and those tests have no right answer.
