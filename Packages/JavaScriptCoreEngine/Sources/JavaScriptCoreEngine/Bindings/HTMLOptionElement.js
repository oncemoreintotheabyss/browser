// HTMLOptionElement: an `option` element, with its text, value, label, index, and
// selectedness (`Selectedness.js`), and the legacy factory function `new Option()`.
// https://html.spec.whatwg.org/multipage/form-elements.html#the-option-element
(function (native, bindings) {
  "use strict";

  const node = (object) => bindings.handle(object);
  const isScript = (handle) => native.localName(handle) === "script" &&
    ["http://www.w3.org/1999/xhtml", "http://www.w3.org/2000/svg"].includes(native.namespaceURI(handle));

  // https://infra.spec.whatwg.org/#strip-and-collapse-ascii-whitespace
  const stripAndCollapse = (text) => text.replace(/[\t\n\f\r ]+/g, " ").replace(/^ | $/g, "");

  // The option's descendant text, but in `script` elements, stripped and collapsed.
  // https://html.spec.whatwg.org/multipage/form-elements.html#dom-option-text
  bindings.optionText = function (option) {
    let text = "";
    const collect = (parent) => {
      for (let child = native.firstChild(parent); child !== null; child = native.nextSibling(child)) {
        const type = native.nodeType(child);
        if (type === 3 || type === 4) text += native.data(child);
        else if (type === 1 && !isScript(child)) collect(child);
      }
    };
    collect(option);
    return stripAndCollapse(text);
  };

  // https://html.spec.whatwg.org/multipage/form-elements.html#concept-option-value
  bindings.optionValue = (option) => native.getAttribute(option, "value") ?? bindings.optionText(option);

  function reflectBoolean(prototype, property, attribute) {
    Object.defineProperty(prototype, property, {
      get() { return native.hasAttribute(node(this), attribute); },
      set(value) {
        if (value) native.setAttribute(node(this), attribute, "");
        else native.removeAttribute(node(this), attribute);
      },
      enumerable: true,
      configurable: true
    });
  }
  bindings.reflectBoolean = reflectBoolean;

  class HTMLOptionElement extends bindings.interfaces.HTMLElement {
    constructor() { bindings.illegalConstructor(); }

    // The form of the select the option is in, if it is in one.
    // https://html.spec.whatwg.org/multipage/form-elements.html#dom-option-form
    get form() {
      const select = bindings.selectOf(node(this));
      return select === null ? null : bindings.wrap(bindings.formOwner(select));
    }

    // https://html.spec.whatwg.org/multipage/form-elements.html#dom-option-label
    get label() { return native.getAttribute(node(this), "label") ?? bindings.optionText(node(this)); }
    set label(value) { native.setAttribute(node(this), "label", String(value)); }

    get selected() { return bindings.isSelected(node(this)); }
    set selected(value) { bindings.setOptionSelected(node(this), Boolean(value)); }

    get value() { return bindings.optionValue(node(this)); }
    set value(value) { native.setAttribute(node(this), "value", String(value)); }

    get text() { return bindings.optionText(node(this)); }
    set text(value) { native.setTextContent(node(this), String(value)); }

    // https://html.spec.whatwg.org/multipage/form-elements.html#dom-option-index
    get index() {
      const select = bindings.selectOf(node(this));
      return select === null ? 0 : bindings.optionsOf(select).indexOf(node(this));
    }
  }
  Object.defineProperty(HTMLOptionElement.prototype, Symbol.toStringTag, {
    value: "HTMLOptionElement", configurable: true
  });
  reflectBoolean(HTMLOptionElement.prototype, "disabled", "disabled");
  reflectBoolean(HTMLOptionElement.prototype, "defaultSelected", "selected");
  bindings.expose("HTMLOptionElement", HTMLOptionElement);

  // The legacy factory function `new Option(text, value, defaultSelected, selected)`.
  // https://html.spec.whatwg.org/multipage/form-elements.html#dom-option
  function Option(text = "", value = undefined, defaultSelected = false, selected = false) {
    if (new.target === undefined) throw new TypeError("Option must be called with new");
    const option = globalThis.document.createElement("option");
    const string = String(text);
    if (string !== "") native.setTextContent(node(option), string);
    if (value !== undefined) native.setAttribute(node(option), "value", String(value));
    if (defaultSelected) native.setAttribute(node(option), "selected", "");
    bindings.initializeSelectedness(node(option), Boolean(selected));
    return option;
  }
  Object.defineProperty(Option, "prototype", { value: HTMLOptionElement.prototype });
  Object.defineProperty(globalThis, "Option", {
    value: Option, writable: true, enumerable: false, configurable: true
  });
})
