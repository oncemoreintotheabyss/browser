# A case decided against is not run, and is a skip in every path

`Ratchet.run` does not call the package's closure for a case decided against, since what it tests may not be built at all and may hang or crash.
`Ratchet.check` turns such a case into the same skip whatever outcome the package found, so a runner whose cases are only known after a page has run needs no code of its own.
Support decisions sit in their own JSON lists in `Tests/SupportDecisions/`, beside the expected failures and the errata, rather than as a third kind of line in the expected-failure list: each entry links where it was decided, and the expected-failure lists stay lists of IDs that `CONFORMANCE_RATCHET=record` can rewrite.
A case supported ahead of its standard is listed too (`"supported": true`), so the decision is on record, and it runs and counts as any other case.
