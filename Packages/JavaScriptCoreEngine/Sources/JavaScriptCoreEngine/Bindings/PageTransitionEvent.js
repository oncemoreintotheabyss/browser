// PageTransitionEvent, which a window fires as its document is shown and hidden.
// https://html.spec.whatwg.org/multipage/nav-history-apis.html#the-pagetransitionevent-interface
(function (native, bindings) {
  "use strict";

  class PageTransitionEvent extends bindings.interfaces.Event {
    #persisted;

    constructor(type, init = {}) {
      if (arguments.length === 0) throw new TypeError("PageTransitionEvent needs a type");
      super(type, init ?? {});
      this.#persisted = Boolean((init ?? {}).persisted);
    }

    get persisted() { return this.#persisted; }
  }
  Object.defineProperty(PageTransitionEvent.prototype, Symbol.toStringTag, {
    value: "PageTransitionEvent", configurable: true
  });

  bindings.expose("PageTransitionEvent", PageTransitionEvent);
})
