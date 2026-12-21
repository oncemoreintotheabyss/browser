# An unexpected failure is run once more before it fails

A case that fails or errors without being on the expected-failure list is run once more before the ratchet fails on it (#2007).
`Ratchet.run` runs just those cases again through the same closure; `Ratchet.check(_:errata:sourceLocation:retryingWith:)` runs the row again through the caller's closure, since its cases are only known once a page has run.
A case that passes the second time passes, and the run prints a warning naming it as flaky, so the flake stays visible; one that fails again keeps its first outcome and fails the run as before.
The results file is written from the final outcomes, so a flake no longer rewrites committed results.

A listed failure is never run again, and neither is an unexpected pass: either would hide a real change.
Something broken every time still fails every time, so the retry hides only what passes sometimes, and those flakes stay open as issues (#1886, #1983).

Rejected: retrying the whole test run, which costs a full run for one slow page.
Rejected: more than one retry, which turns a case that passes one time in three into a pass.
Rejected: marking flaky cases in the expected-failure lists, which would let them fail forever without notice.
