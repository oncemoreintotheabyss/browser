# `NavigationFailure` is a struct with a `reason` enum, a `url`, and a `description`, not an enum with an `other(description:)` case

Every failure has a URL and an engine description worth showing, not only the unclassified ones.
It does not conform to `Error`: nothing throws it.
