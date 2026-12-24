// UIEvent, the event a user interface fires, with the window it happened in.
// https://w3c.github.io/uievents/#interface-uievent
(function (native, bindings) {
  "use strict";

  // https://webidl.spec.whatwg.org/#js-long
  const toLong = (value) => {
    const number = Math.trunc(Number(value));
    return Number.isFinite(number) ? number | 0 : 0;
  };
  bindings.toLong = toLong;

  // https://webidl.spec.whatwg.org/#js-unsigned-long
  const toUnsignedLong = (value) => {
    const number = Math.trunc(Number(value));
    return Number.isFinite(number) ? number >>> 0 : 0;
  };

  // A `Window?` member: a window, or null for undefined or null; anything else is a TypeError.
  bindings.toWindowOrNull = function (value) {
    if (value === undefined || value === null) return null;
    if (!bindings.isWindow(value)) throw new TypeError("The view is not a Window");
    return value;
  };

  const states = new WeakMap();
  const state = (event) => {
    const found = states.get(event);
    if (found === undefined) throw new TypeError("Illegal invocation");
    return found;
  };

  class UIEvent extends bindings.interfaces.Event {
    constructor(type, init = undefined) {
      if (arguments.length === 0) throw new TypeError("UIEvent needs a type");
      const options = init ?? {};
      super(type, options);
      states.set(this, {
        view: bindings.toWindowOrNull(options.view),
        detail: toLong(options.detail ?? 0),
        which: toUnsignedLong(options.which ?? 0),
      });
    }

    get view() { return state(this).view; }
    get detail() { return state(this).detail; }
    get which() { return state(this).which; }

    // https://w3c.github.io/uievents/#dom-uievent-inituievent
    initUIEvent(type, bubbles = false, cancelable = false, view = null, detail = 0) {
      if (arguments.length === 0) throw new TypeError("initUIEvent() needs a type");
      const own = state(this);
      if (bindings.eventState(this).dispatching) return;
      this.initEvent(type, bubbles, cancelable);
      own.view = bindings.toWindowOrNull(view);
      own.detail = toLong(detail);
    }
  }
  Object.defineProperty(UIEvent.prototype, Symbol.toStringTag, { value: "UIEvent", configurable: true });

  bindings.expose("UIEvent", UIEvent);
})
