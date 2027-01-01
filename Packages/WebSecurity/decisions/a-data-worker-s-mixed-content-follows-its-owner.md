# A data: worker's mixed content follows its owner

(issue 1595).
A worker prohibits mixed security contexts when its own origin is potentially trustworthy or when its owner prohibits them (`MixedContent.init(workerOrigin:ownerProhibitsMixedSecurityContexts:)`).
Mixed Content 4.3 looks at a client's origin and, for a window, its ancestors, so as written it does not restrict a `data:` worker, whose origin is opaque: a worker an `https` page makes could load over `http` what the page cannot.
Upstream's generated `mixed-content/gen/*worker*-data.*` files expect those requests blocked, and HTML already answers "is a secure context" for a worker by its owner.
Rejected: following 4.3 as written, which leaves that way around the page's own protection.
