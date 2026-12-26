// HTMLTextAreaElement: a `textarea` element, whose default value is its child text and whose
// value a script sets apart from it (`ControlState.js`).
// https://html.spec.whatwg.org/multipage/form-elements.html#the-textarea-element
(function (native, bindings) {
  "use strict";

  const node = (object) => bindings.handle(object);

  class HTMLTextAreaElement extends bindings.interfaces.HTMLElement {
    constructor() { bindings.illegalConstructor(); }

    get form() {
      const form = bindings.formOwner(node(this));
      return form === null ? null : bindings.wrap(form);
    }

    // https://html.spec.whatwg.org/multipage/form-elements.html#dom-textarea-type
    get type() { return "textarea"; }

    // https://html.spec.whatwg.org/multipage/form-elements.html#dom-textarea-defaultvalue
    get defaultValue() { return native.textContent(node(this)) ?? ""; }
    set defaultValue(value) { native.setTextContent(node(this), String(value)); }

    // https://html.spec.whatwg.org/multipage/form-elements.html#dom-textarea-value
    get value() { return bindings.textareaValue(node(this)); }
    set value(value) { bindings.setControlValue(node(this), value === null ? "" : String(value)); }

    // https://html.spec.whatwg.org/multipage/form-elements.html#dom-textarea-textlength
    get textLength() { return this.value.length; }
  }
  Object.defineProperty(HTMLTextAreaElement.prototype, Symbol.toStringTag, {
    value: "HTMLTextAreaElement", configurable: true
  });

  const prototype = HTMLTextAreaElement.prototype;
  bindings.reflectString(prototype, "dirName", "dirname");
  bindings.reflectBoolean(prototype, "disabled", "disabled");
  bindings.reflectString(prototype, "name", "name");
  bindings.reflectString(prototype, "placeholder", "placeholder");
  bindings.reflectBoolean(prototype, "readOnly", "readonly");
  bindings.reflectBoolean(prototype, "required", "required");
  bindings.reflectString(prototype, "wrap", "wrap");
  bindings.expose("HTMLTextAreaElement", HTMLTextAreaElement);
})
