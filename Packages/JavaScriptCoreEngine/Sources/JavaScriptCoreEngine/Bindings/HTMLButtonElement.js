// HTMLButtonElement: a `button` element, with its type and its reflected attributes.
// https://html.spec.whatwg.org/multipage/form-elements.html#the-button-element
(function (native, bindings) {
  "use strict";

  const node = (object) => bindings.handle(object);

  class HTMLButtonElement extends bindings.interfaces.HTMLElement {
    constructor() { bindings.illegalConstructor(); }

    get form() {
      const form = bindings.formOwner(node(this));
      return form === null ? null : bindings.wrap(form);
    }
  }
  Object.defineProperty(HTMLButtonElement.prototype, Symbol.toStringTag, {
    value: "HTMLButtonElement", configurable: true
  });

  const prototype = HTMLButtonElement.prototype;
  bindings.reflectBoolean(prototype, "disabled", "disabled");
  bindings.reflectString(prototype, "name", "name");
  // https://html.spec.whatwg.org/multipage/form-elements.html#attr-button-type
  bindings.reflectEnumerated(prototype, "type", "type", ["submit", "reset", "button"]);
  bindings.reflectString(prototype, "value", "value");
  bindings.expose("HTMLButtonElement", HTMLButtonElement);
})
