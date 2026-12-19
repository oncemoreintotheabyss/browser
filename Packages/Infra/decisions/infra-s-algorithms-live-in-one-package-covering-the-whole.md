# Infra's algorithms live in one package covering the whole standard, except its data structures and conventions

Decided by the owner in #1737, so that no algorithm is implemented twice and drifts.
The package is a leaf: other packages depend on it, and it depends on none.
Out of scope: the data structures, which are Swift's own types, and the conventions for writing algorithms.
Rejected: a narrow `Base64` package, which would leave the other Infra helpers copied around the repo.
Rejected: `atob()` written in JavaScript on `Uint8Array.fromBase64`, which would be a second forgiving-base64 beside the Swift one.
Rejected: script engines depending on Fetch for base64; they reach Infra through a `ScriptEngineInterface` contract instead.
