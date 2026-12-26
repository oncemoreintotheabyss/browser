// HTMLFormControlsCollection: a form's `elements`, live, whose named getter gives a
// RadioNodeList for a name more than one of its elements has.
// https://html.spec.whatwg.org/multipage/common-dom-interfaces.html#htmlformcontrolscollection
(function (native, bindings) {
  "use strict";

  // The handles among `handles` whose ID or `name` is `name`.
  // https://html.spec.whatwg.org/multipage/common-dom-interfaces.html#dom-htmlformcontrolscollection-nameditem
  bindings.handlesNamed = (handles, name) => handles.filter((handle) =>
    native.getAttribute(handle, "id") === name || native.getAttribute(handle, "name") === name);

  // The element of `form`'s controls `name` names, a RadioNodeList when more than one has it,
  // or null.
  function namedControl(form, name) {
    if (name === "") return null;
    const named = () => bindings.handlesNamed(bindings.formControls(form), name);
    const matches = named();
    if (matches.length === 0) return null;
    return matches.length === 1 ? bindings.wrap(matches[0]) : bindings.radioNodeList(named);
  }

  const forms = new WeakMap();
  const formOf = (collection) => {
    const form = forms.get(collection);
    if (form === undefined) throw new TypeError("Illegal invocation");
    return form;
  };

  class HTMLFormControlsCollection extends bindings.interfaces.HTMLCollection {
    constructor() { bindings.illegalConstructor(); }

    namedItem(name) { return namedControl(formOf(this), `${name}`); }
  }
  Object.defineProperty(HTMLFormControlsCollection.prototype, Symbol.toStringTag, {
    value: "HTMLFormControlsCollection", configurable: true
  });

  // The `elements` of the form with this handle.
  bindings.formControlsCollection = function (form) {
    const collection = bindings.legacyCollection(
      HTMLFormControlsCollection.prototype,
      () => bindings.formControls(form).map(bindings.wrap),
      (elements, name) => namedControl(form, name));
    forms.set(collection, form);
    return collection;
  };
  bindings.expose("HTMLFormControlsCollection", HTMLFormControlsCollection);
})
