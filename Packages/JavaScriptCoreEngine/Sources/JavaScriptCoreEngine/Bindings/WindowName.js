// The window's name: the target name that `open()` and a `target` attribute find it by, which
// stays the same across its navigations. An iframe's window starts with the iframe's `name`,
// and a window `open()` opened with its target. A detached window has none.
// https://html.spec.whatwg.org/multipage/nav-history-apis.html#dom-name
(function (native, bindings) {
  "use strict";

  Object.defineProperty(globalThis, "name", {
    get() { return native.targetName(); },
    set(value) { native.setTargetName(`${value}`); },
    enumerable: true,
    configurable: true
  });
})
