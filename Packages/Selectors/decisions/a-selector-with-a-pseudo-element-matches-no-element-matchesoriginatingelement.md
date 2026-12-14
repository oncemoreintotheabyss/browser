# A selector with a pseudo-element matches no element; `matchesOriginatingElement` ignores the pseudo-element

`querySelector("div::before")` must find nothing, and Style must find the `div`.
Two entry points say which is meant.
Rejected: one `matches` that silently ignored the pseudo-element.
