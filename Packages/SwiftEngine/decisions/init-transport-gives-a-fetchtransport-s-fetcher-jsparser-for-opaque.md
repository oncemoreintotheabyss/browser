# `init(transport:)` gives a `FetchTransport`'s fetcher JSParser for opaque-response blocking, unless it has a check of its own

(#1428), so every initializer gets it from one place.
JSParser already arrived through WebSecurity.
ORB reads a "no-cors" body it could not decide by type whole and parses it once more.
Rejected: JavaScriptCore's syntax check (a second engine's opinion of what parses), and leaving the check out (Fetch then counts every body that is not JSON as a script).
