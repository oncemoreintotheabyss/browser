# `WebURL.Origin` is not `Equatable`

Two opaque origins are never the same origin, even when computed from the same URL, and a value type has no identity to express that; a synthesized `==` would call them equal.
The Security component (P5) has to mint identities for opaque origins before comparing.
