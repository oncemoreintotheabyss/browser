# DOMSelectorTree is in a test-support target that the unit and conformance tests share

The unit tests (fixtures, benchmark, caches) and the wpt ratchets both match against a real `DOMTree` through `DOMSelectorTree`.
It lives in `SelectorsTestSupport`, a target that is not a product, under `Tests/SelectorsTestSupport`, and both test targets depend on it.
Its type and methods are `public` and `@inlinable`, as the copy a library takes must be, so the matcher is still specialized for it across the module boundary.
Rejected: a copy in each test target, since there is one implementation per algorithm.
Rejected: keeping the ratchets' dependencies in `SelectorsTests` so that it can hold the only copy, since that is what made the unit tests slow to build and run.
Rejected: a library product, since nothing outside the package should depend on a test conformer.
