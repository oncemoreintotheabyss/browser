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

  // [Replaceable] readonly attribute WindowProxy self and frames: the window itself.
  // https://html.spec.whatwg.org/multipage/nav-history-apis.html#dom-self
  bindings.defineReplaceable("self", () => bindings.window);
  bindings.defineReplaceable("frames", () => bindings.window);

  // A top-level window's parent and top are itself; an iframe's window's are those of the
  // window holding the iframe (`bindings.parentWindow`), and a detached window has neither.
  // https://html.spec.whatwg.org/multipage/nav-history-apis.html#dom-parent
  // https://html.spec.whatwg.org/multipage/nav-history-apis.html#dom-top
  // [Replaceable] readonly attribute WindowProxy? parent.
  bindings.defineReplaceable("parent", () => {
    if (bindings.detached) return null;
    return bindings.parentWindow ?? bindings.window;
  });
  Object.defineProperty(globalThis, "top", {
    get() {
      if (bindings.detached) return null;
      return bindings.parentWindow === undefined ? bindings.window : bindings.parentWindow.top;
    },
    enumerable: true,
    configurable: true
  });

  // The window's child windows by index, in the tree order of their iframes: one getter per
  // index, which the bindings add and remove as the count changes.
  // https://html.spec.whatwg.org/multipage/nav-history-apis.html#accessing-other-browsing-contexts
  let indexed = 0;
  bindings.refreshFrameIndices = function (count) {
    for (let index = indexed; index < count; index += 1) {
      Object.defineProperty(globalThis, index, {
        get() { return native.frameAt(index) ?? undefined; },
        enumerable: true,
        configurable: true
      });
    }
    for (let index = count; index < indexed; index += 1) delete globalThis[index];
    indexed = count;
  };

  // [Replaceable] readonly attribute unsigned long length: the window's child windows.
  // https://html.spec.whatwg.org/multipage/nav-history-apis.html#dom-length
  bindings.defineReplaceable("length", () => native.frameCount?.() ?? 0);

  // [Replaceable] readonly attribute USVString origin: the window's document's origin,
  // serialized.
  // https://html.spec.whatwg.org/multipage/webappapis.html#dom-origin
  bindings.defineReplaceable("origin", () => native.windowOrigin());

  // [Replaceable] readonly attribute (Event or undefined) event: the event the window's
  // listeners are handling, which EventTarget.js sets around each listener it calls.
  // https://html.spec.whatwg.org/multipage/nav-history-apis.html#dom-window-event
  bindings.currentEvent = undefined;
  bindings.defineReplaceable("event", () => bindings.currentEvent);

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
