// The window's name: the target name that `open()` and a `target` attribute find it by, which
// stays the same across its navigations. An iframe's window starts with the iframe's `name`,
// and a window `open()` opened with its target. A detached window has none.
// https://html.spec.whatwg.org/multipage/nav-history-apis.html#dom-name
(function (native, bindings) {
  "use strict";

  // Each window's native functions, by its global, shared by every realm.
  const names = bindings.sharedWeakMap("windowNames");
  names.set(globalThis, { get: native.targetName, set: native.setTargetName });

  // The functions of the window an accessor is called on: this realm's own for no receiver,
  // which `==` would also take `document.all` for, or the window the receiver is, of any realm.
  // https://webidl.spec.whatwg.org/#dfn-attribute-getter
  function nameOf(receiver) {
    const isMissing = receiver === undefined || receiver === null;
    const found = names.get(isMissing ? globalThis : bindings.windowOf(receiver));
    if (found === undefined) throw new TypeError("Illegal invocation");
    return found;
  }

  Object.defineProperty(globalThis, "name", {
    get() { return nameOf(this).get(); },
    set(value) {
      const target = nameOf(this);
      target.set(`${value}`);
    },
    enumerable: true,
    configurable: true
  });
})
