# An ancestor Bloom filter, because it measured a third faster

Each filed selector keeps up to four hashes of the IDs, classes, and local names its compound selectors to the left of a child or descendant combinator require (`AncestorFilter.ancestorHashes`); the tree walk keeps a counting Bloom filter of its ancestors' hashes, pushing on entering an element and popping after its `::after`.
A selector whose required hash is certainly absent is skipped before the matcher runs.
On the benchmark page this took styling from 202.7 ms to 132.1 ms.
Counters are 32-bit, so no document is deep enough to wrap one into a false "absent".
Names are hashed in ASCII lowercase, so the filter stays a necessary condition in case-sensitive and case-insensitive documents alike.
Rejected for now: nth-index caches and `:has()` filters, which nothing measured yet asks for.
