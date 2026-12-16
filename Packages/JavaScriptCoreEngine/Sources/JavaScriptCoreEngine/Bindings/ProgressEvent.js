// ProgressEvent, which XMLHttpRequest fires.
// https://xhr.spec.whatwg.org/#interface-progressevent
(function (native, bindings) {
  "use strict";

  // https://webidl.spec.whatwg.org/#es-double
  function double(value) {
    const number = Number(value);
    if (!Number.isFinite(number)) throw new TypeError("The value is not a finite number");
    return number;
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
      this.#loaded = double(options.loaded ?? 0);
      this.#total = double(options.total ?? 0);
    }

    get lengthComputable() { return this.#lengthComputable; }
    get loaded() { return this.#loaded; }
    get total() { return this.#total; }
  }
  bindings.enumerateMembers(ProgressEvent);
  Object.defineProperty(ProgressEvent.prototype, Symbol.toStringTag, { value: "ProgressEvent", configurable: true });

  bindings.expose("ProgressEvent", ProgressEvent);
})
