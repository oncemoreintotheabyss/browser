# `Fragment` is an enum of small structs

One case per kind of fragment, each with its own struct, and a three-line `Codable` that writes the case name as the single key.
Rejected: one struct with a `kind` and optional fields (every text fragment would carry three empty `EdgeSizes`, and nothing would say which fields go with which kind).
The compiler's enum coding was rejected only because it writes an unlabelled value as `{ "box": { "_0": { ... } } }`.
