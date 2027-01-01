// What a window takes over from the initial about:blank one it replaces, when their documents
// have the same origin: HTML keeps that window for the new document, so a listener, a handler,
// or a property that a script put on it, as an opener does to a window it just opened, is
// still there.
// https://html.spec.whatwg.org/multipage/document-lifecycle.html#initialise-the-document-object
(function (native, bindings) {
  "use strict";

  bindings.globalWindow = globalThis;

  bindings.takeOverWindow = function (replaced) {
    const old = replaced.globalWindow;
    for (const key of Reflect.ownKeys(old)) {
      if (!(key in globalThis)) Object.defineProperty(globalThis, key, Reflect.getOwnPropertyDescriptor(old, key));
    }
    for (const { type, callback, capture, once, passive } of replaced.windowListeners()) {
      if (replaced.isHandlerListener(callback)) globalThis[`on${type}`] = old[`on${type}`];
      else globalThis.addEventListener(type, callback, { capture, once, passive });
    }
    globalThis.onerror = old.onerror;
  };
})
