// HTMLInputElement: an `input` element, with its value in the mode its type gives and its
// checkedness (`ControlState.js`), and its reflected attributes. Nothing chooses a file yet: a
// file upload's list of files is always empty, and its value the empty string.
// https://html.spec.whatwg.org/multipage/input.html#the-input-element
(function (native, bindings) {
  "use strict";

  const node = (object) => bindings.handle(object);

  // https://html.spec.whatwg.org/multipage/input.html#dom-input-value
  const valueModes = {
    button: "default", checkbox: "default/on", file: "filename", hidden: "default", image: "default",
    radio: "default/on", reset: "default", submit: "default"
  };
  const valueMode = (input) => valueModes[bindings.inputType(input)] ?? "value";

  // The indeterminate IDL attribute's flag, which no content attribute keeps.
  const indeterminate = new WeakSet();
  bindings.isIndeterminate = (input) => indeterminate.has(bindings.wrap(input));
  bindings.setIndeterminate = function (input, value) {
    if (value) indeterminate.add(bindings.wrap(input));
    else indeterminate.delete(bindings.wrap(input));
  };

  // Each file upload's `FileList`, made when a script first asks for it.
  const fileLists = new WeakMap();
  function fileList(input) {
    if (!fileLists.has(input)) fileLists.set(input, bindings.makeFileList([]));
    return fileLists.get(input);
  }

  class HTMLInputElement extends bindings.interfaces.HTMLElement {
    constructor() { bindings.illegalConstructor(); }

    get form() {
      const form = bindings.formOwner(node(this));
      return form === null ? null : bindings.wrap(form);
    }

    // https://html.spec.whatwg.org/multipage/input.html#dom-input-type
    get type() { return bindings.inputType(node(this)); }
    set type(value) { native.setAttribute(node(this), "type", String(value)); }

    get value() {
      const input = node(this);
      switch (valueMode(input)) {
        case "default": return native.getAttribute(input, "value") ?? "";
        case "default/on": return native.getAttribute(input, "value") ?? "on";
        case "filename": return "";
        default: return bindings.inputValue(input);
      }
    }

    set value(value) {
      const input = node(this);
      const string = value === null ? "" : String(value);
      switch (valueMode(input)) {
        case "filename":
          if (string !== "") throw bindings.makeDOMException("InvalidStateError", "An input's files are not set by value");
          return;
        case "value":
          bindings.setControlValue(input, string);
          return;
        default:
          native.setAttribute(input, "value", string);
      }
    }

    // https://html.spec.whatwg.org/multipage/input.html#dom-input-files
    get files() { return valueMode(node(this)) === "filename" ? fileList(this) : null; }

    // https://html.spec.whatwg.org/multipage/input.html#dom-input-checked
    get checked() { return bindings.checkedness(node(this)); }
    set checked(value) { bindings.setCheckedness(node(this), Boolean(value)); }

    // https://html.spec.whatwg.org/multipage/input.html#dom-input-indeterminate
    get indeterminate() { return indeterminate.has(this); }
    set indeterminate(value) {
      if (value) indeterminate.add(this);
      else indeterminate.delete(this);
    }
  }
  Object.defineProperty(HTMLInputElement.prototype, Symbol.toStringTag, {
    value: "HTMLInputElement", configurable: true
  });

  const prototype = HTMLInputElement.prototype;
  bindings.reflectString(prototype, "accept", "accept");
  bindings.reflectString(prototype, "alt", "alt");
  bindings.reflectBoolean(prototype, "defaultChecked", "checked");
  bindings.reflectString(prototype, "defaultValue", "value");
  bindings.reflectString(prototype, "dirName", "dirname");
  bindings.reflectBoolean(prototype, "disabled", "disabled");
  bindings.reflectString(prototype, "max", "max");
  bindings.reflectString(prototype, "min", "min");
  bindings.reflectBoolean(prototype, "multiple", "multiple");
  bindings.reflectString(prototype, "name", "name");
  bindings.reflectString(prototype, "pattern", "pattern");
  bindings.reflectString(prototype, "placeholder", "placeholder");
  bindings.reflectBoolean(prototype, "readOnly", "readonly");
  bindings.reflectBoolean(prototype, "required", "required");
  bindings.reflectString(prototype, "step", "step");
  bindings.expose("HTMLInputElement", HTMLInputElement);
})
