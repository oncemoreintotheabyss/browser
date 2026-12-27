# The page reports violations to the engine through a reporter the engine gives the host

`SecurityPolicyViolationReporting` is a protocol the engine's bindings conform to, which they give the `DocumentHost` they reach the page through as its weak `violationReporting`.
The page reports there the violations it finds where the engine does not look, such as the Content Security Policy checks of the `script` elements it prepares.
Rejected: a requirement on `ScriptRealm`, because the page prepares a script a script inserted with only the host, not the realm, and every test realm would have to conform.
Rejected: a method on `ScriptElementPreparation`, because the parser's scripts have none.
Rejected: dispatching a `SecurityPolicyViolationEvent` from a script the page runs, because the event would not be trusted, and the engine already fires the events Trusted Types and `WebSocket` report.
It is weak because the bindings keep the host.
