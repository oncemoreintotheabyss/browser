// MessageEvent, which EventSource fires. No ports or sources exist yet, so `source` is
// null unless one is given and `ports` is empty unless given.
// https://html.spec.whatwg.org/multipage/comms.html#the-messageevent-interface
(function (native, bindings) {
  "use strict";

  const messages = new WeakMap();

  function state(event) {
    const found = messages.get(event);
    if (found === undefined) throw new TypeError("Illegal invocation");
    return found;
  }

  class MessageEvent extends bindings.interfaces.Event {
    constructor(type, init = undefined) {
      if (arguments.length === 0) throw new TypeError("MessageEvent needs a type");
      const options = init ?? {};
      super(type, options);
      const ports = options.ports === undefined ? [] : Array.from(options.ports);
      messages.set(this, {
        data: options.data === undefined ? null : options.data,
        origin: options.origin === undefined ? "" : `${options.origin}`,
        lastEventId: options.lastEventId === undefined ? "" : `${options.lastEventId}`,
        source: options.source ?? null,
        ports: Object.freeze(ports),
      });
    }

    get data() { return state(this).data; }
    get origin() { return state(this).origin; }
    get lastEventId() { return state(this).lastEventId; }
    get source() { return state(this).source; }
    get ports() { return state(this).ports; }
  }
  Object.defineProperty(MessageEvent.prototype, Symbol.toStringTag, { value: "MessageEvent", configurable: true });

  bindings.expose("MessageEvent", MessageEvent);
})
