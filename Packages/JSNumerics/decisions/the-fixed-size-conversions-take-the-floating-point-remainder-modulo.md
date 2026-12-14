# The fixed-size conversions take the floating-point remainder modulo 2^32, then truncate the bits

`truncatingRemainder` is exact, so there is one code path for every magnitude.
Rejected: converting through `Int64` with a separate path for values beyond 2^63.
