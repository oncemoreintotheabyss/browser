# The store-specific tests run against both stores (`StoreKind`): `StoreKindTests` covers each table operation through the public API, and the whole http-state parser corpus runs on both and must give the same results

The algorithm tests run on the in-memory store only, since the algorithms are the same code for both.
