# What the unit and conformance tests share is a test-support target

The unit tests and the ratchets both load fixtures over `FixtureNetwork`, read `.headers` files with `HeadersFile`, and read html5lib's encoding format with `HTML5LibEncodingCase`.
They live in `DocumentLoaderTestSupport`, a target that is not a product, under `Tests/DocumentLoaderTestSupport`, with their members `public`, and both test targets depend on it.
Rejected: a copy in each test target, since there is one implementation per algorithm.
Rejected: keeping the ratchets in `DocumentLoaderTests` so that it holds the only copy, since then the unit tests cannot run without them.
