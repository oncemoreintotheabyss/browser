# An iframe's WindowProxy is a JavaScript Proxy

(#2330.)
Each iframe's browsing context has one `Proxy` (`WindowProxy.js`), made by the window holding the iframe, that forwards every operation to the global of the frame's current window; a navigation points it at the new one.
`contentWindow`, `window[n]`, `parent` and `top` of the frame's own iframes, a message's `source`, and the frame's own `window`, `self`, and `frames` are the proxy; `globalThis` and a sloppy function's `this` are still the global.
A top-level window has no proxy: nothing navigates it, so its global stands for itself.
The window's own methods unwrap a proxy passed as `this` (`bindings.windowOf`), so `frame.contentWindow.addEventListener()` reaches the frame's listeners.
A Proxy cannot report a non-configurable property its target lacks, so the proxy reports the window's non-configurable properties (`window`, `document`) as configurable; one a script defines non-configurable through the proxy is also defined on the target, so the definition does not throw.
After a navigation, such a property is no longer on the window it forwards to, and reading its descriptor throws `TypeError`.
Event listeners see the global as the event's `target` and `currentTarget`, not the proxy.
Rejected: retargeting JavaScriptCore's own global proxy (`JSGlobalProxy`), which WebKit's `JSWindowProxy` does through private API the C and Objective-C APIs do not expose.
Rejected: reusing the realm across navigations (see "A navigated iframe gets a new window, even from its initial about:blank").
