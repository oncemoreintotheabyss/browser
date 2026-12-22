# Temporal's exact times and time durations are Int128 nanoseconds

The specification computes with mathematical values: epoch nanoseconds up to 8.64 × 10^21, and time durations up to 2^53 seconds, about 9 × 10^24 nanoseconds.
Both fit Swift's `Int128` (about 1.7 × 10^38) with room for the products and sums between steps, so exact arithmetic needs no BigInt.
A Duration's ten fields stay Numbers, as its internal slots are; IsValidDuration and the rounding operations turn its days and time fields into one `Int128` of nanoseconds, after checking each field against the limit so that the conversion and the sum cannot overflow.
Only `epochNanoseconds` and its kin cross into JSNumerics' `BigInteger`, at the boundary.
Rejected: `BigInteger` throughout, which allocates for every step of every operation; and `Double`, which loses nanoseconds past 2^53.
