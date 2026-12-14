# `parseInt` is exact in every radix

The specification lets an implementation drop decimal digits after the 20th and approximate any radix that is not a power of two; the digits are instead accumulated in a small big-natural type and rounded once.
Work stays bounded because accumulation stops as soon as the value passes 2^1024, where the answer is Infinity whatever follows.
Rejected: accumulating in a `Double`, which is what the allowance is for and which gives results that differ between engines.
