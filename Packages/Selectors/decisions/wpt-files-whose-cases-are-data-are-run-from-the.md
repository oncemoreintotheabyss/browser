# wpt files whose cases are data are run from the pinned checkout, not ported

The attribute-case tests are lists of strings in a script; a 100-line reader of JavaScript array literals turns them into a conformance test that tracks upstream and has a real ratchet.
Rejected: converting them to fixture files once, which goes stale, and evaluating the script, which needs a JavaScript engine.
