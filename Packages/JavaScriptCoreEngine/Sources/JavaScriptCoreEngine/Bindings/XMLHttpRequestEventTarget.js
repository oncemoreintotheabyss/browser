// XMLHttpRequestEventTarget and XMLHttpRequestUpload, with their event handler attributes.
// https://xhr.spec.whatwg.org/#xmlhttprequesteventtarget
// https://html.spec.whatwg.org/multipage/webappapis.html#event-handler-attributes
(function (native, bindings) {
  "use strict";

  const making = Symbol("making an XMLHttpRequest event target");
  bindings.makingXMLHttpRequestEventTarget = making;

  const addListener = bindings.interfaces.EventTarget.prototype.addEventListener;
  const removeListener = bindings.interfaces.EventTarget.prototype.removeEventListener;

  // Each target's event handlers by type: the handler and the listener that calls it,
  // added when a handler is first set and removed when it is set to null.
  const handlers = new WeakMap();

  function slotsOf(target) {
    let slots = handlers.get(target);
    if (slots === undefined) {
      slots = new Map();
      handlers.set(target, slots);
    }
    return slots;
  }

  // Defines the `on<type>` attribute on an interface's prototype.
  bindings.defineEventHandler = function (constructor, type) {
    Object.defineProperty(constructor.prototype, `on${type}`, {
      get() {
        const slot = slotsOf(this).get(type);
        return slot === undefined ? null : slot.callback;
      },
      set(value) {
        const slots = slotsOf(this);
        const callback = typeof value === "function" || (typeof value === "object" && value !== null) ? value : null;
        const slot = slots.get(type);
        if (callback === null) {
          if (slot !== undefined) removeListener.call(this, type, slot.listener);
          slots.delete(type);
          return;
        }
        if (slot !== undefined) {
          slot.callback = callback;
          return;
        }
        const target = this;
        const created = { callback, listener: null };
        created.listener = function (event) {
          if (typeof created.callback !== "function") return;
          const returned = created.callback.call(target, event);
          if (returned === false) event.preventDefault();
        };
        slots.set(type, created);
        addListener.call(this, type, created.listener);
      },
      enumerable: true,
      configurable: true,
    });
  };

  class XMLHttpRequestEventTarget extends bindings.interfaces.EventTarget {
    constructor(token = undefined) {
      if (token !== making) throw new TypeError("Illegal constructor");
      super();
    }
  }
  for (const type of ["loadstart", "progress", "abort", "error", "load", "timeout", "loadend"]) {
    bindings.defineEventHandler(XMLHttpRequestEventTarget, type);
  }
  Object.defineProperty(XMLHttpRequestEventTarget.prototype, Symbol.toStringTag, {
    value: "XMLHttpRequestEventTarget", configurable: true,
  });

  class XMLHttpRequestUpload extends XMLHttpRequestEventTarget {
    constructor(token = undefined) {
      if (token !== making) throw new TypeError("Illegal constructor");
      super(making);
    }
  }
  Object.defineProperty(XMLHttpRequestUpload.prototype, Symbol.toStringTag, {
    value: "XMLHttpRequestUpload", configurable: true,
  });

  bindings.expose("XMLHttpRequestEventTarget", XMLHttpRequestEventTarget);
  bindings.expose("XMLHttpRequestUpload", XMLHttpRequestUpload);
})
