// SubmitEvent, which a form fires as it is submitted (HTMLFormElement.js).
// https://html.spec.whatwg.org/multipage/form-control-infrastructure.html#the-submitevent-interface
(function (native, bindings) {
  "use strict";

  class SubmitEvent extends bindings.interfaces.Event {
    #submitter;

    constructor(type, init = {}) {
      if (arguments.length === 0) throw new TypeError("SubmitEvent needs a type");
      const submitter = (init ?? {}).submitter ?? null;
      if (submitter !== null && !(submitter instanceof bindings.interfaces.HTMLElement)) {
        throw new TypeError("submitter is not an HTMLElement");
      }
      super(type, init ?? {});
      this.#submitter = submitter;
    }

    get submitter() { return this.#submitter; }
  }
  Object.defineProperty(SubmitEvent.prototype, Symbol.toStringTag, {
    value: "SubmitEvent", configurable: true
  });

  bindings.expose("SubmitEvent", SubmitEvent);
})
