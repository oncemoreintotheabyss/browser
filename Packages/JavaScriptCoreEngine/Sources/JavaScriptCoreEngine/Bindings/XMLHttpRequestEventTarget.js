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

  // Defines the `on<type>` attribute on an interface's prototype, its accessors named as Web
  // IDL names them and throwing for an object `isInstance` does not accept. `targetOf` gives
  // the event target an accepted object stands for: itself, but the window for whatever
  // JavaScriptCore passes a global accessor as `this`.
  bindings.defineEventHandler = function (constructor, type, isInstance, targetOf = (object) => object) {
    const name = `on${type}`;
    const checked = (object) => {
      if (!isInstance(object)) throw new TypeError("Illegal invocation");
      return targetOf(object);
    };
    const accessors = {
      get [name]() {
        const slot = slotsOf(checked(this)).get(type);
        return slot === undefined ? null : slot.callback;
      },
      set [name](value) {
        const target = checked(this);
        const slots = slotsOf(target);
        const callback = typeof value === "function" || (typeof value === "object" && value !== null) ? value : null;
        const slot = slots.get(type);
        if (callback === null) {
          if (slot !== undefined) removeListener.call(target, type, slot.listener);
          slots.delete(type);
          return;
        }
        if (slot !== undefined) {
          slot.callback = callback;
          return;
        }
        const created = { callback, listener: null };
        created.listener = function (event) {
          if (typeof created.callback !== "function") return;
          const returned = created.callback.call(target, event);
          if (returned === false) event.preventDefault();
        };
        slots.set(type, created);
        addListener.call(target, type, created.listener);
      },
    };
    Object.defineProperty(constructor.prototype, name, {
      ...Object.getOwnPropertyDescriptor(accessors, name), enumerable: true, configurable: true,
    });
  };

  const targets = new WeakSet();

  class XMLHttpRequestEventTarget extends bindings.interfaces.EventTarget {
    constructor(token = undefined) {
      if (token !== making) throw new TypeError("Illegal constructor");
      super();
      targets.add(this);
    }
  }
  for (const type of ["loadstart", "progress", "abort", "error", "load", "timeout", "loadend"]) {
    bindings.defineEventHandler(XMLHttpRequestEventTarget, type, (object) => targets.has(object));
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
