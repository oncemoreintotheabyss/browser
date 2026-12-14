# ORB follows annevk/orb, the algorithm the Fetch standard points to, with its JavaScript step behind a protocol

(#1030).
"Parses as JavaScript" needs a parser, and Fetch must not depend on JSParser, so `Fetcher` takes a `JavaScriptSyntaxChecking` (tests give it JSParser); without one, a body that is not JSON counts as a script, which lets through more than ORB would but never blocks a script.
A body ORB reads is handed on from its first byte (`PeekingBodyReader`), and one it reads whole becomes bytes.
Not decoded as windows-1252 but as ISO 8859-1, which differs only in 0x80 to 0x9F.
`unknown-mime-type.sub.any.js`'s 404 subtest stays an expected failure: the algorithm blocks a status that is not ok before it allows a missing MIME type, and the test expects it allowed.
Rejected: Chromium's heuristics in place of the algorithm.
