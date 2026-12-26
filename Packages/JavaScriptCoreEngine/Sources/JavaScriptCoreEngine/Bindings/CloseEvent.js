// CloseEvent, which a WebSocket fires when its connection closes.
// https://websockets.spec.whatwg.org/#the-closeevent-interface
(function (native, bindings) {
  "use strict";

  const closes = new WeakMap();

  function state(event) {
    const found = closes.get(event);
    if (found === undefined) throw new TypeError("Illegal invocation");
    return found;
  }

  class CloseEvent extends bindings.interfaces.Event {
    constructor(type, init = undefined) {
      if (arguments.length === 0) throw new TypeError("CloseEvent needs a type");
      const options = init ?? {};
      super(type, options);
      closes.set(this, {
        wasClean: Boolean(options.wasClean),
        // unsigned short
        code: options.code === undefined ? 0 : Number(options.code) & 0xFFFF,
        reason: options.reason === undefined ? "" : bindings.usvString(options.reason),
      });
    }

    get wasClean() { return state(this).wasClean; }
    get code() { return state(this).code; }
    get reason() { return state(this).reason; }
  }
  Object.defineProperty(CloseEvent.prototype, Symbol.toStringTag, { value: "CloseEvent", configurable: true });

  bindings.expose("CloseEvent", CloseEvent);
})
