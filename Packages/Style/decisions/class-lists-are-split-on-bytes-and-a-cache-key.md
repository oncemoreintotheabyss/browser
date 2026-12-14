# Class lists are split on bytes, and a cache key hashes its parent once

The `class` attribute was split twice per element (rule buckets and the ancestor filter) into `Character`-split, Unicode-lowercased strings.
Now it is split on its UTF-8 bytes at ASCII white space; bucket keys are ASCII-lowercased (`asciiLowercased()` returns the string itself when it has no uppercase ASCII), on both the rule and the element side, so a class or ID with non-ASCII uppercase letters goes in a bucket by its own spelling and the matcher still decides; the ancestor filter hashes each class straight from the bytes.
The style cache's key used to hash the whole parent `ComputedElement` for every child; `CacheKey` now carries the parent's hash, computed once and remembered while the next element has the same parent (comparing a parent with itself is a few pointer comparisons, since copies share their groups).
Together about 18% faster on the benchmark page (see Benchmark).
Rejected: interning parents by identity, which `ComputedElement` (a value) does not have.
