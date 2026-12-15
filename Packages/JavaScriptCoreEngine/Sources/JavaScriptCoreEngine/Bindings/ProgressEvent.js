// ProgressEvent, which XMLHttpRequest fires.
// https://xhr.spec.whatwg.org/#interface-progressevent
(function (native, bindings) {
  "use strict";

  // https://webidl.spec.whatwg.org/#es-unsigned-long-long
  function unsignedLongLong(value) {
    const number = Math.trunc(Number(value));
    if (!Number.isFinite(number)) return 0;
    const modulo = 2 ** 64;
    const remainder = number % modulo;
    return remainder < 0 ? remainder + modulo : remainder;
  }

  class ProgressEvent extends bindings.interfaces.Event {
    #lengthComputable;
    #loaded;
    #total;

    constructor(type, init = {}) {
      if (arguments.length === 0) throw new TypeError("ProgressEvent needs a type");
      super(type, init ?? {});
      const options = init ?? {};
      this.#lengthComputable = Boolean(options.lengthComputable);
      this.#loaded = unsignedLongLong(options.loaded ?? 0);
      this.#total = unsignedLongLong(options.total ?? 0);
    }

    get lengthComputable() { return this.#lengthComputable; }
    get loaded() { return this.#loaded; }
    get total() { return this.#total; }
  }
  Object.defineProperty(ProgressEvent.prototype, Symbol.toStringTag, { value: "ProgressEvent", configurable: true });

  bindings.expose("ProgressEvent", ProgressEvent);
})
