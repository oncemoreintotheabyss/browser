// HTMLAnchorElement: an `a` element, with HTMLHyperlinkElementUtils' URL members.
// https://html.spec.whatwg.org/multipage/text-level-semantics.html#the-a-element
(function (native, bindings) {
  "use strict";

  class HTMLAnchorElement extends bindings.interfaces.HTMLElement {
    constructor() { bindings.illegalConstructor(); }
  }
  bindings.mixin(HTMLAnchorElement, bindings.HTMLHyperlinkElementUtils);
  bindings.expose("HTMLAnchorElement", HTMLAnchorElement);
})
