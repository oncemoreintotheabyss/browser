# The page fires a parser script's error through events the engine gives the host

`ScriptElementEvents` is a protocol the engine's bindings conform to, which they give the `DocumentHost` they reach the page through as its weak `scriptElementEvents`, as they give it `violationReporting`.
The page fires `error` there at a `script` element the parser inserted whose result is null, since it runs the parser's scripts itself and the engine never hands them over.
Rejected: a `ScriptElementPreparation` for each parser script, because the engine would have to see every parser script before the page runs it, and the page decides when they run.
Rejected: adding the method to `SecurityPolicyViolationReporting`, because a failed fetch fires `error` too, with no violation.
Rejected: dispatching the event from a script the page runs, because the event would not be trusted.
It is weak because the bindings keep the host.
