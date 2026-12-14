# Array.prototype's methods follow the specification's generic steps, with no fast paths

Every method works through [[Get]], [[HasProperty]], and the "OrThrow" operations on any array-like, counting each iteration toward the step limit, and roots what it holds across calls into scripts.
Index ranges are walked with strides, never materialized, since an array-like's `length` may be 2^53 - 1.
Dense-array fast paths wait for profiles.
`sort` is a stable bottom-up merge sort whose comparisons may throw.
