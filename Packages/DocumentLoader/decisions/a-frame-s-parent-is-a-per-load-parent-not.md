# A frame's parent is a per-load `parent:`, not a loader setting

(issue 1078): one loader loads a page and its frames, each frame with its own container.
The loader compares the parent's origin with the one it gives the child (from the response's URL) and applies the UTF-16 rule itself, so the ports no longer model them.
Rejected: passing the parent's encoding as `defaultEncoding`, as the ports used to, which inherited across origins and from UTF-16 parents, and came after UTF-8 detection rather than before it.
Origins are DOM `DocumentOrigin`s, so an opaque child (a new opaque origin) never inherits.
`decode` takes no parent: a fragment has no container document.
