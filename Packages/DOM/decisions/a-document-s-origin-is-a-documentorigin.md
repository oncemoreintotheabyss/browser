# A document's origin is a `DocumentOrigin`

A tuple origin is kept as its serialization, which WebURL makes canonical, so `==` is same origin; an opaque origin is an `OpaqueOriginID`, because two opaque origins both serialize as `null` and still differ.
The origin lives in the document's record, so it travels with the tree's snapshots.
Rejected: a plain string (loses opaque identity); a token in DOM with a table from token to WebURL's `Origin` kept by the host (outside the value-type tree, it falls out of step with snapshots); depending on WebURL (breaks the leaf).

`OpaqueOriginID()` mints from one process-wide atomic counter, not a counter the browsing-context owner keeps: a new document's origin is a new opaque origin, so DOM must mint too, and two counters would hand out the same IDs.
With several processes it must become globally unique (a UUID, say), which changes nothing outside this type.

The origin's domain is not part of `DocumentOrigin` (issue 1074), so `==` stays same origin and every `switch` over the enum still compiles.
Rejected: a domain in `.tuple`, which would make two same-origin documents unequal once one sets `document.domain`.
The standard's origin is one shared object, so a later `document.domain` reaches every document holding it: a creator and the `about:blank` or `srcdoc` document that inherits its origin, and a document and its clone.
Each document's record holds an `OriginIdentity` (minted like `OpaqueOriginID`), which `inheritOrigin` and cloning copy and `setOrigin` replaces, and the tree keeps the domain per identity (issue 1194).
Rejected: a reference type holding the domain, which would break a snapshot of the tree; copying the domain into every sharer on each set, which needs the same identity to find them.
Limit: the sharing is within one `DOMTree`, which holds every document that can exchange nodes; documents in two trees each keep their own domain.
The setter's checks (sandboxing, the `document-domain` policy, the registrable domain suffix) need the URL parser and live above DOM.
