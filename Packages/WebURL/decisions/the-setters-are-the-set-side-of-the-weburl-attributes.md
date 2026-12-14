# The setters are the `set` side of the `WebURL.Attributes` properties (`url.attributes.host = "example.org"`), not methods on `WebURL`

They take the interface's strings and follow its rule that an unacceptable value is ignored without an error, so they belong with the interface's getters.
Rejected: `mutating func setHost(_:)` and friends on `WebURL`, which would put two meanings of `host` and `port` on one type.
