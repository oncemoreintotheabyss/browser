# Integers below 2^53 skip digit generation in radixes other than 10

They are their own shortest digits, so `String(_:radix:)` writes them directly; `(255).toString(16)` and `id.toString(36)` are the common calls.
The generic path is still tested on the same integers.
