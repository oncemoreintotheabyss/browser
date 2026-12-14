# The tree protocol is elements only, with an associated `Element` type

Sibling and child reads skip other nodes inside the conformer, where the node kinds are known.
The matcher is generic over the tree and every matching function is `@inlinable`, so a conformer's reads are direct, inlinable calls in the hot loop even across modules.
Rejected: an existential (`any SelectorTree`), which makes each read a dynamic call; and closures for the reads, the same cost with more to set up.
