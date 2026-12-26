// HTMLAreaElement: an `area` element, with HTMLHyperlinkElementUtils' URL members.
// https://html.spec.whatwg.org/multipage/image-maps.html#the-area-element
(function (native, bindings) {
  "use strict";

  class HTMLAreaElement extends bindings.interfaces.HTMLElement {
    constructor() { bindings.illegalConstructor(); }
  }
  bindings.mixin(HTMLAreaElement, bindings.HTMLHyperlinkElementUtils);
  bindings.expose("HTMLAreaElement", HTMLAreaElement);
})
