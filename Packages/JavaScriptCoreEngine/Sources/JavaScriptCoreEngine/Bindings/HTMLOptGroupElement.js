// HTMLOptGroupElement: an `optgroup` element, with its reflected attributes.
// https://html.spec.whatwg.org/multipage/form-elements.html#the-optgroup-element
(function (native, bindings) {
  "use strict";

  const node = (object) => bindings.handle(object);

  class HTMLOptGroupElement extends bindings.interfaces.HTMLElement {
    constructor() { bindings.illegalConstructor(); }

    get label() { return native.getAttribute(node(this), "label") ?? ""; }
    set label(value) { native.setAttribute(node(this), "label", String(value)); }
  }
  Object.defineProperty(HTMLOptGroupElement.prototype, Symbol.toStringTag, {
    value: "HTMLOptGroupElement", configurable: true
  });
  bindings.reflectBoolean(HTMLOptGroupElement.prototype, "disabled", "disabled");
  bindings.expose("HTMLOptGroupElement", HTMLOptGroupElement);
})
