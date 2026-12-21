// What the window adds over the document: `document`, getComputedStyle(), and named
// access to elements by their ID.
// https://html.spec.whatwg.org/multipage/nav-history-apis.html#the-window-object
(function (native, bindings) {
  "use strict";

  // [Global=Window, Exposed=Window] interface Window : EventTarget. Its members stay on the
  // global itself. The global cannot change its prototype, but the prototype of its
  // JavaScriptCore class (WindowGlobal) can, so Window.prototype goes under that.
  class Window extends bindings.interfaces.EventTarget {
    constructor() {
      bindings.illegalConstructor();
    }
  }
  Object.defineProperty(Window.prototype, Symbol.toStringTag, { value: "Window", configurable: true });
  bindings.expose("Window", Window);
  Object.setPrototypeOf(Object.getPrototypeOf(globalThis), Window.prototype);

  // [LegacyUnforgeable] readonly attribute Document document.
  Object.defineProperty(globalThis, "document", {
    get() { return bindings.wrap(native.document()); },
    enumerable: true,
    configurable: false
  });

  // A top-level window with no opener: its parent and top are itself.
  // https://html.spec.whatwg.org/multipage/nav-history-apis.html#dom-parent
  for (const name of ["parent", "top"]) {
    Object.defineProperty(globalThis, name, {
      get() { return globalThis; }, enumerable: true, configurable: true
    });
  }
  Object.defineProperty(globalThis, "opener", {
    value: null, writable: true, enumerable: true, configurable: true
  });

  // https://drafts.csswg.org/cssom/#dom-window-getcomputedstyle
  Object.defineProperty(globalThis, "getComputedStyle", {
    value: function getComputedStyle(element, pseudoElement) {
      if (!(element instanceof bindings.interfaces.Element)) {
        throw new TypeError("getComputedStyle needs an Element");
      }
      const pseudo = pseudoElement === undefined || pseudoElement === null || pseudoElement === ""
        ? null : String(pseudoElement);
      return bindings.computedStyle(bindings.handle(element), pseudo);
    },
    writable: true,
    configurable: true,
    enumerable: true
  });

  // Named access on the window object, for elements with an ID. A browser puts these on a
  // named properties object in the global's prototype chain; JavaScriptCore will not let
  // the global's prototype change, so each name is an accessor on the global itself,
  // configurable so that a script's own `var`, `function`, `let`, or assignment of the same
  // name replaces it. Names are added before each script runs.
  // https://html.spec.whatwg.org/multipage/nav-history-apis.html#named-access-on-the-window-object
  const named = new Set();
  bindings.refreshNamedElements = function () {
    for (const id of native.namedElementIDs()) {
      if (named.has(id) || Object.prototype.hasOwnProperty.call(globalThis, id)) continue;
      named.add(id);
      Object.defineProperty(globalThis, id, {
        get() { return globalThis.document?.getElementById(id) ?? undefined; },
        set(value) {
          Object.defineProperty(globalThis, id, {
            value, writable: true, enumerable: true, configurable: true
          });
        },
        enumerable: false,
        configurable: true
      });
    }
  };
})
