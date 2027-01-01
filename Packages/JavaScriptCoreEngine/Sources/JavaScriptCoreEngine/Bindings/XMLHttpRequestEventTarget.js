// XMLHttpRequestEventTarget and XMLHttpRequestUpload, with their event handler attributes.
// https://xhr.spec.whatwg.org/#xmlhttprequesteventtarget
// https://html.spec.whatwg.org/multipage/webappapis.html#event-handler-attributes
(function (native, bindings) {
  "use strict";

  const making = Symbol("making an XMLHttpRequest event target");
  bindings.makingXMLHttpRequestEventTarget = making;

  const addListener = bindings.interfaces.EventTarget.prototype.addEventListener;
  const removeListener = bindings.interfaces.EventTarget.prototype.removeEventListener;

  // Each target's event handlers by type: the handler, or the text of the content attribute
  // not compiled yet (its internal raw uncompiled handler), and the listener that calls it,
  // added when a handler is first set and removed when it is set to null.
  const handlers = new WeakMap();

  // Every listener that calls an event handler, which tells it from one a page added.
  const handlerListeners = new WeakSet();
  bindings.isHandlerListener = (callback) => handlerListeners.has(callback);

  function slotsOf(target) {
    let slots = handlers.get(target);
    if (slots === undefined) {
      slots = new Map();
      handlers.set(target, slots);
    }
    return slots;
  }

  // "Get the current value of the event handler": a content attribute's text is compiled
  // the first time it is asked for, and a handler that does not compile is null.
  // https://html.spec.whatwg.org/multipage/webappapis.html#getting-the-current-value-of-the-event-handler
  function currentValue(target, type, slot) {
    if (slot.uncompiled !== undefined) {
      const text = slot.uncompiled;
      slot.uncompiled = undefined;
      slot.callback = bindings.compileEventHandler(slot.element, type, text);
    }
    return slot.callback;
  }

  // "Activate an event handler": adds the listener that calls the handler.
  // https://html.spec.whatwg.org/multipage/webappapis.html#activate-an-event-handler
  function activate(target, type, slot) {
    slot.listener = function (event) {
      const callback = currentValue(target, type, slot);
      if (typeof callback !== "function") return;
      const returned = callback.call(target, event);
      if (returned === false) event.preventDefault();
    };
    handlerListeners.add(slot.listener);
    slotsOf(target).set(type, slot);
    addListener.call(target, type, slot.listener);
  }

  // "Deactivate an event handler": removes the listener and forgets the handler.
  // https://html.spec.whatwg.org/multipage/webappapis.html#deactivate-an-event-handler
  function deactivate(target, type) {
    const slots = slotsOf(target);
    const slot = slots.get(type);
    if (slot !== undefined) removeListener.call(target, type, slot.listener);
    slots.delete(type);
  }

  // An event handler content attribute of `element` set to `text`, or removed (`text` null),
  // for the handler of `target`, the element itself but its window for a body's or frameset's
  // window handlers: the attribute change steps of event handler content attributes.
  // https://html.spec.whatwg.org/multipage/webappapis.html#event-handler-attributes:concept-element-attributes-change-ext
  bindings.setEventHandlerText = function (target, type, text, element = target) {
    if (text === null) return deactivate(target, type);
    const slot = slotsOf(target).get(type);
    if (slot === undefined) return activate(target, type, { callback: null, uncompiled: text, element, listener: null });
    slot.callback = null;
    slot.uncompiled = text;
    slot.element = element;
  };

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
        const target = checked(this);
        const slot = slotsOf(target).get(type);
        return slot === undefined ? null : currentValue(target, type, slot);
      },
      set [name](value) {
        const target = checked(this);
        const callback = typeof value === "function" || (typeof value === "object" && value !== null) ? value : null;
        if (callback === null) return deactivate(target, type);
        const slot = slotsOf(target).get(type);
        if (slot === undefined) return activate(target, type, { callback, uncompiled: undefined, listener: null });
        slot.callback = callback;
        slot.uncompiled = undefined;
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
