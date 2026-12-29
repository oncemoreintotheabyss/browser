// HashChangeEvent, which a window fires when a navigation to a fragment changes its
// document's URL's fragment.
// https://html.spec.whatwg.org/multipage/nav-history-apis.html#the-hashchangeevent-interface
(function (native, bindings) {
  "use strict";

  class HashChangeEvent extends bindings.interfaces.Event {
    #oldURL;
    #newURL;

    constructor(type, init = {}) {
      if (arguments.length === 0) throw new TypeError("HashChangeEvent needs a type");
      super(type, init ?? {});
      const { oldURL = "", newURL = "" } = init ?? {};
      this.#oldURL = bindings.usvString(oldURL);
      this.#newURL = bindings.usvString(newURL);
    }

    get newURL() { return this.#newURL; }
    get oldURL() { return this.#oldURL; }
  }
  Object.defineProperty(HashChangeEvent.prototype, Symbol.toStringTag, {
    value: "HashChangeEvent", configurable: true
  });

  bindings.expose("HashChangeEvent", HashChangeEvent);
})
