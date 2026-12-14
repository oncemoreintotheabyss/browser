# The tree and its side tables travel together as `DocumentTree`

The DOM package does not model form owners, so they live in a dictionary next to the `DOMTree`, in one value.
Rejected: extending `DOMTree` from here (stored state cannot be added in an extension), and two `inout` arguments on every call.
