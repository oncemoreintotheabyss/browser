# Kind-specific reads return nil for other kinds

Chosen: `tree.localName(of:)`, `tree.data(of:)`, `tree.target(of:)` and the like return nil when the node is not of the kind that has that property, and kind-specific writes (`setAttribute`, `setData`) do nothing.

Rejected: trapping with a precondition.
A browser must not crash on a confused caller, and the Bindings package dispatches on the wrapper's class, so it never asks the wrong kind in practice.
Rejected: a typed handle per kind (`ElementID`, `TextID`).
It multiplies the API and every traversal would have to convert back and forth.
