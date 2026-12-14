# A node's origin is a number, not a DOM `NodeID`

The contract may not depend on DOM, so that Layout and Paint can be built and tested without it.
`StyledNodeOrigin.node` is a `UInt64` that Style fills from a `NodeID` and maps back.
Rejected: a generic parameter on the tree (it would spread through every signature in Layout and Paint for a value neither reads).
