// HTMLFrameSetElement: a `frameset` element, whose window handlers are its window's.
// https://html.spec.whatwg.org/multipage/obsolete.html#htmlframesetelement
(function (native, bindings) {
  "use strict";

  class HTMLFrameSetElement extends bindings.interfaces.HTMLElement {
    constructor() { bindings.illegalConstructor(); }
  }
  bindings.defineWindowHandlers(HTMLFrameSetElement);
  Object.defineProperty(HTMLFrameSetElement.prototype, Symbol.toStringTag, {
    value: "HTMLFrameSetElement", configurable: true
  });
  bindings.expose("HTMLFrameSetElement", HTMLFrameSetElement);
})
