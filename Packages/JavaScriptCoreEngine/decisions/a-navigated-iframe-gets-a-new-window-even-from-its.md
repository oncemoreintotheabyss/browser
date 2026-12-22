# A navigated iframe gets a new window, even from its initial about:blank

HTML keeps the initial about:blank document's `Window` when a navigation replaces it with a same-origin document.
Here every navigation makes a new realm, and the old one is detached, so `contentWindow` is a different object after the iframe's `load`.
A reused realm would need the host to swap its tree under bindings that keep wrappers by node, whose node IDs a new tree reuses.
Rejected for now: reusing the realm; a `WindowProxy` that stays the same object across navigations would be the place to fix the difference.
A navigation to about:blank after the first insertion loads nothing and fires no `load`.
