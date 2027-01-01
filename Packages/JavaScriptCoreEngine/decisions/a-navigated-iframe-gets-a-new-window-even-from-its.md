# A navigated iframe gets a new window, even from its initial about:blank

HTML keeps the initial about:blank document's `Window` when a navigation replaces it with a same-origin document.
Here every navigation makes a new realm, and the old one is detached, so a script that kept the old window's global (its own `globalThis`, or a function of it) keeps a detached window.
A reused realm would need the host to swap its tree under bindings that keep wrappers by node, whose node IDs a new tree reuses.
Rejected for now: reusing the realm.
Instead, a same-origin document that replaces an initial about:blank one takes over what a script put on its window (#4002): its event listeners, its event handlers, and its own properties that the new global lacks, so `window.open(url).onload = …` hears the page load.
A `const`, `let`, or `class` a script declared in the old window, and a change it made to a built-in, are not taken over.
Scripts reach a frame's window through its `WindowProxy` (#2330; see "An iframe's WindowProxy is a JavaScript Proxy"), so `contentWindow` stays the same object across the navigation all the same.
A navigation to about:blank after the first insertion loads nothing and fires no `load`.
