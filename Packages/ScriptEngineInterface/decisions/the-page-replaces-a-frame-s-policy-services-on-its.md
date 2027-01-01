# The page replaces a frame's policy services on its host

(#4034, #3904).
A frame's document has a policy container of its own, from its response or cloned from its creator's, so the page sets the services that answer for one (the Content Security Policy checks, the base URLs, and what fetches, loads frames, runs scripts, and makes connections) on the host `FrameNavigation.makeWindow()` gives it.
Those nine `DocumentHost` properties are therefore `var`s, the others stay `let`s, and the engine must not keep a copy of one: it reads each when it needs it.
`fetcher` alone is also read as the realm is made, since a realm without one has no `fetch()`, so it can be replaced but not added.
`computedStyle` stays a `let`: it depends on which inline styles were blocked, which one record can keep for every document.
An about:blank document's host takes its creator's services as they are, since its policy container is a clone of its creator's.
Rejected: one set of services for every document, each told which document is asking; a frame's tree is its own, so a `NodeID` names a different node in each, and the trees have no identity to tell them apart.
Rejected: a policy container's identity kept in `DOM` beside the document's origin; the policy container is HTML's, not the DOM's.
