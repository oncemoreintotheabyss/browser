# `xmlViolation.test` is excluded from the conformance run

Its expected output assumes the "coercing an HTML DOM into an infoset" tweaks, which are optional and belong to whoever builds an XML infoset.
Rejected: running it and listing its tests as permanent expected failures.
