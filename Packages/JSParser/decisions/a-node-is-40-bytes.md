# A node is 40 bytes

`JSNodeID?` costs 8 bytes in a payload because `UInt32` has no spare bit pattern.
Rejected for now: a sentinel index for "no node" (24 to 32 bytes per node, but every consumer has to remember to check); revisit if memory for large scripts matters.
