// HTMLDataListElement: a `datalist` element, whose `options` are its `option` descendants.
// https://html.spec.whatwg.org/multipage/form-elements.html#the-datalist-element
(function (native, bindings) {
  "use strict";

  const collections = new WeakMap();

  class HTMLDataListElement extends bindings.interfaces.HTMLElement {
    constructor() { bindings.illegalConstructor(); }

    // https://html.spec.whatwg.org/multipage/form-elements.html#dom-datalist-options
    get options() {
      if (!collections.has(this)) {
        const datalist = bindings.handle(this);
        collections.set(this, bindings.liveHTMLCollection(() =>
          native.getElementsByTagName(datalist, "option").filter((option) =>
            native.namespaceURI(option) === "http://www.w3.org/1999/xhtml")));
      }
      return collections.get(this);
    }
  }
  Object.defineProperty(HTMLDataListElement.prototype, Symbol.toStringTag, {
    value: "HTMLDataListElement", configurable: true
  });
  bindings.expose("HTMLDataListElement", HTMLDataListElement);
})
