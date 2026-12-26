// Constructing the entry list of a form, for `new FormData(form, submitter)`: the form's
// submittable elements in tree order, read from their attributes, since this engine keeps no
// control state of its own yet (no value or checkedness a script set apart from them). An image
// button submitter's coordinates are always 0.
// https://html.spec.whatwg.org/multipage/form-control-infrastructure.html#constructing-the-form-data-set
(function (native, bindings) {
  "use strict";

  const htmlNamespace = "http://www.w3.org/1999/xhtml";

  const isHTML = (handle, ...names) =>
    native.namespaceURI(handle) === htmlNamespace && names.includes(native.localName(handle));

  const asciiLowercase = (string) => string.replace(/[A-Z]/g, (letter) => letter.toLowerCase());

  // https://html.spec.whatwg.org/multipage/input.html#attr-input-type
  const inputTypes = ["hidden", "text", "search", "tel", "url", "email", "password", "date", "month",
    "week", "time", "datetime-local", "number", "range", "color", "checkbox", "radio", "file",
    "submit", "image", "reset", "button"];

  function inputType(handle) {
    const type = asciiLowercase(native.getAttribute(handle, "type") ?? "");
    return inputTypes.includes(type) ? type : "text";
  }

  // https://html.spec.whatwg.org/multipage/input.html#radio-button-state-(type=radio)
  bindings.isRadioButton = (handle) => isHTML(handle, "input") && inputType(handle) === "radio";

  // https://html.spec.whatwg.org/multipage/forms.html#concept-submit-button
  bindings.isSubmitButton = function (handle) {
    if (isHTML(handle, "button")) {
      const type = asciiLowercase(native.getAttribute(handle, "type") ?? "");
      return type !== "reset" && type !== "button";
    }
    return isHTML(handle, "input") && ["image", "submit"].includes(inputType(handle));
  };

  function rootOf(handle) {
    let node = handle;
    for (let parent = native.parent(node); parent !== null; parent = native.parent(node)) node = parent;
    return node;
  }

  // https://html.spec.whatwg.org/multipage/form-control-infrastructure.html#form-owner
  bindings.formOwner = function (handle) {
    const id = native.getAttribute(handle, "form");
    if (id !== null) {
      if (!native.isConnected(handle)) return null;
      const found = native.getElementById(rootOf(handle), id);
      return found !== null && isHTML(found, "form") ? found : null;
    }
    for (let parent = native.parent(handle); parent !== null; parent = native.parent(parent)) {
      if (isHTML(parent, "form")) return parent;
    }
    return null;
  };

  // https://html.spec.whatwg.org/multipage/forms.html#category-listed
  const isListed = (handle) =>
    isHTML(handle, "button", "fieldset", "input", "object", "output", "select", "textarea");

  // The listed elements whose form owner is `form`, in tree order, but image buttons: what
  // the form's `elements` holds, and its indexed properties.
  // https://html.spec.whatwg.org/multipage/forms.html#dom-form-elements
  bindings.formControls = (form) => native.getElementsByTagName(rootOf(form), "*").filter((handle) =>
    isListed(handle) && !(isHTML(handle, "input") && inputType(handle) === "image")
    && bindings.formOwner(handle) === form);

  // The `img` elements whose form owner is `form`: those whose nearest `form` ancestor it is,
  // since an `img` has no `form` attribute.
  bindings.formImages = (form) => native.getElementsByTagName(form, "img").filter((handle) => {
    let parent = native.parent(handle);
    while (parent !== null && !isHTML(parent, "form")) parent = native.parent(parent);
    return isHTML(handle, "img") && parent === form;
  });

  // https://html.spec.whatwg.org/multipage/form-control-infrastructure.html#concept-fe-disabled
  bindings.isDisabledFormControl = (handle) =>
    isHTML(handle, "button", "input", "select", "textarea") && isDisabled(handle);

  function isDisabled(handle) {
    if (native.hasAttribute(handle, "disabled")) return true;
    let child = handle;
    for (let parent = native.parent(handle); parent !== null; child = parent, parent = native.parent(parent)) {
      if (!isHTML(parent, "fieldset") || !native.hasAttribute(parent, "disabled")) continue;
      const firstLegend = native.children(parent).find((element) => isHTML(element, "legend"));
      if (firstLegend === undefined || firstLegend !== child) return true;
    }
    return false;
  }

  function hasDatalistAncestor(handle) {
    for (let parent = native.parent(handle); parent !== null; parent = native.parent(parent)) {
      if (isHTML(parent, "datalist")) return true;
    }
    return false;
  }

  // https://html.spec.whatwg.org/multipage/forms.html#concept-button
  const isButton = (handle) => isHTML(handle, "button")
    || (isHTML(handle, "input") && ["button", "image", "reset", "submit"].includes(inputType(handle)));

  function isSkipped(handle, submitter) {
    if (hasDatalistAncestor(handle) || isDisabled(handle)) return true;
    if (isButton(handle)) return handle !== submitter;
    if (isHTML(handle, "input") && ["checkbox", "radio"].includes(inputType(handle))) {
      return !native.hasAttribute(handle, "checked");
    }
    return false;
  }

  // The select's options and whether each is selected, as its selectedness setting algorithm
  // leaves them when no script has changed them.
  // https://html.spec.whatwg.org/multipage/form-elements.html#selectedness-setting-algorithm
  function selectedOptions(select) {
    const options = [];
    for (const child of native.children(select)) {
      if (isHTML(child, "option")) options.push(child);
      else if (isHTML(child, "optgroup")) options.push(...native.children(child).filter((option) => isHTML(option, "option")));
    }
    const selected = options.filter((option) => native.hasAttribute(option, "selected"));
    if (native.hasAttribute(select, "multiple")) return selected;
    if (selected.length > 0) return [selected[selected.length - 1]];
    const size = Number.parseInt(native.getAttribute(select, "size") ?? "", 10);
    if (size > 1) return [];
    const first = options.find((option) => !isOptionDisabled(option));
    return first === undefined ? [] : [first];
  }

  function isOptionDisabled(option) {
    if (native.hasAttribute(option, "disabled")) return true;
    const parent = native.parent(option);
    return parent !== null && isHTML(parent, "optgroup") && native.hasAttribute(parent, "disabled");
  }

  // https://html.spec.whatwg.org/multipage/form-elements.html#concept-option-value
  function optionValue(option) {
    const value = native.getAttribute(option, "value");
    if (value !== null) return value;
    return (native.textContent(option) ?? "").replace(/[\t\n\f\r ]+/g, " ").trim();
  }

  // The forms whose entry lists are being built: their constructing entry list flags.
  const constructing = new Set();

  // The form's entry list, after a `formdata` event at the form has seen it; null when the form
  // is building one already.
  bindings.constructEntryList = function (form, submitter) {
    if (constructing.has(form)) return null;
    constructing.add(form);
    try {
      const formData = bindings.makeFormData(controlEntries(form, submitter));
      const event = new bindings.interfaces.FormDataEvent("formdata", { formData, bubbles: true });
      bindings.wrap(form).dispatchEvent(bindings.trusted(event));
      return bindings.formDataEntries(formData).map(([name, value]) => [name, value]);
    } finally {
      constructing.delete(form);
    }
  };

  function controlEntries(form, submitter) {
    const entries = [];
    const append = (name, value) => entries.push([bindings.usvString(name), value]);
    const fields = native.getElementsByTagName(rootOf(form), "*").filter((handle) =>
      isHTML(handle, "button", "input", "object", "select", "textarea")
      && bindings.formOwner(handle) === form);
    for (const field of fields) {
      if (isSkipped(field, submitter)) continue;
      const name = native.getAttribute(field, "name") ?? "";
      if (isHTML(field, "input") && inputType(field) === "image") {
        const prefix = name === "" ? "" : `${name}.`;
        append(`${prefix}x`, "0");
        append(`${prefix}y`, "0");
        continue;
      }
      if (name === "" || isHTML(field, "object")) continue;
      appendField(field, name, append);
    }
    return entries;
  }

  function appendField(field, name, append) {
    if (isHTML(field, "select")) {
      for (const option of selectedOptions(field)) {
        if (!isOptionDisabled(option)) append(name, bindings.usvString(optionValue(option)));
      }
      return;
    }
    if (isHTML(field, "textarea")) {
      const value = (native.textContent(field) ?? "").replace(/\r\n?/g, "\n");
      append(name, bindings.usvString(value));
      appendDirname(field, append);
      return;
    }
    const value = native.getAttribute(field, "value");
    if (isHTML(field, "button")) {
      append(name, bindings.usvString(value ?? ""));
      return;
    }
    appendInput(field, name, value, append);
  }

  function appendInput(field, name, value, append) {
    const type = inputType(field);
    if (type === "checkbox" || type === "radio") {
      append(name, bindings.usvString(value ?? "on"));
    } else if (type === "file") {
      append(name, bindings.makeFile(new Uint8Array(0), "", "application/octet-stream", Date.now()));
    } else if (type === "hidden" && asciiLowercase(name) === "_charset_") {
      append(name, "UTF-8");
    } else {
      append(name, bindings.usvString(bindings.sanitizedInputValue(type, value ?? "")));
      appendDirname(field, append);
    }
  }

  // https://html.spec.whatwg.org/multipage/form-control-infrastructure.html#attr-fe-dirname
  function appendDirname(field, append) {
    const textual = isHTML(field, "textarea") || ["search", "text"].includes(inputType(field));
    const dirname = native.getAttribute(field, "dirname");
    if (textual && dirname !== null && dirname !== "") append(dirname, "ltr");
  }
})
