# color-scheme and content are read from StyledDocument, not the contract

`color-scheme` and `content` are properties Style keeps for itself: Style resolves `light-dark()` and the system colors by the first, and builds generated boxes from the second, so Layout and Paint never read them.
`getComputedStyle()` reads them through `StyledDocument.ownPropertyValue(_:of:)`, as it reads custom properties through `customPropertyValue(_:of:)`; `StyledDocument` keeps them only for elements where either is not `normal`.
`content` keeps the alternative text after `/` for this, though nothing renders it.
They read as empty on a pseudo-element, as custom properties do.
Rejected: adding both to `StyleOutput`'s `ComputedStyle`, a contract change that every consumer would carry for a value only scripts read.
