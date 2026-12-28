// HTMLBodyElement: a `body` element, whose window handlers are its window's.
// https://html.spec.whatwg.org/multipage/sections.html#the-body-element
(function (native, bindings) {
  "use strict";

  class HTMLBodyElement extends bindings.interfaces.HTMLElement {
    constructor() { bindings.illegalConstructor(); }
  }
  bindings.defineWindowHandlers(HTMLBodyElement);
  Object.defineProperty(HTMLBodyElement.prototype, Symbol.toStringTag, {
    value: "HTMLBodyElement", configurable: true
  });
  bindings.expose("HTMLBodyElement", HTMLBodyElement);
})
