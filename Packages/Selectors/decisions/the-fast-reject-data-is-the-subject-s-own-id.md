# The fast-reject data is the subject's own ID, classes, and local name, and no more

`ComplexSelector.bucketKey` reads the rightmost compound selector and does not look inside `:is()` or `:where()`.
That is what a rule hash needs, and it is always a necessary condition.
Rejected for now: ancestor hashes for a bloom filter, which only pay once Style has a filter to test them against and a way to keep it current; they can be computed from the same data when it does.
