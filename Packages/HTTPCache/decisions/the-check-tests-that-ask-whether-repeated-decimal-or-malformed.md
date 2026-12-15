# The `check` tests that ask whether repeated, decimal, or malformed `max-age` is still used are left failing

Section 4.2.1 lets a cache use the first of repeated directives, which this one does, and treat a response with an invalid one as stale, which this one does too.
The tests that want the later of two `max-age` directives, or a decimal or malformed one, used have no right answer.
