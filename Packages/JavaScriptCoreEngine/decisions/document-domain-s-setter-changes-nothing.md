# document.domain's setter changes nothing

The setter throws `SecurityError` for a document with no browsing context or an opaque origin, and otherwise returns without setting the origin's domain.
That is the standard's outcome in an origin-keyed agent cluster, which is what Chromium gives a page by default, and nothing here makes site-keyed agent clusters.
It does not check that the value is a registrable domain suffix of the effective domain, since the bindings have no public suffix list; with no change to make, a value that check would refuse goes through silently instead of throwing.
Leaving the setter out was rejected: `document.domain` is then a getter-only accessor, and a strict-mode page that sets it throws `TypeError`, as web-platform-tests' `FileAPI/url/multi-global-origin-serialization.sub.html` did.
Setting the domain for real, with the suffix check, stays with #1193.
