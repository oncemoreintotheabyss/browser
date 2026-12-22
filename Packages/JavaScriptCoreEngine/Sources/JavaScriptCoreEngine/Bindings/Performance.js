// Performance and the window's performance: now() and timeOrigin, read from the wall clock
// to the millisecond, which coarsens them as the standard allows. The timeline and its
// entries are not here.
// https://w3c.github.io/hr-time/#the-performance-interface
(function (native, bindings) {
  "use strict";

  const making = Symbol("making a Performance");
  const performances = new WeakSet();
  const timeOrigin = Date.now();

  function checked(object) {
    if (!performances.has(object)) throw new TypeError("Illegal invocation");
    return object;
  }

  class Performance extends bindings.interfaces.EventTarget {
    constructor(token = undefined) {
      if (token !== making) bindings.illegalConstructor();
      super();
      performances.add(this);
    }

    now() {
      checked(this);
      return Math.max(0, Date.now() - timeOrigin);
    }

    get timeOrigin() {
      checked(this);
      return timeOrigin;
    }

    toJSON() {
      checked(this);
      return { timeOrigin };
    }
  }
  Object.defineProperty(Performance.prototype, Symbol.toStringTag, { value: "Performance", configurable: true });
  bindings.expose("Performance", Performance);

  // [Replaceable] readonly attribute Performance performance.
  const performance = new Performance(making);
  Object.defineProperty(globalThis, "performance", {
    get() { return performance; },
    set(value) {
      Object.defineProperty(globalThis, "performance", { value, writable: true, enumerable: true, configurable: true });
    },
    enumerable: true,
    configurable: true
  });
})
