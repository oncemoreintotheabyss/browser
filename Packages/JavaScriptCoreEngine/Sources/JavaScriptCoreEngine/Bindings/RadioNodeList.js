// RadioNodeList: the elements a form, or its `elements`, has under one name, live, with the
// value of the checked radio button among them. A radio button's checkedness is its `checked`
// attribute, since no control keeps a checkedness of its own yet (see Decisions).
// https://html.spec.whatwg.org/multipage/common-dom-interfaces.html#radionodelist
(function (native, bindings) {
  "use strict";

  const radioButtons = (list) => bindings.collectionItems(list).map(bindings.handle)
    .filter(bindings.isRadioButton);

  // A radio button's value: its `value` attribute, or "on" without one.
  // https://html.spec.whatwg.org/multipage/input.html#dom-input-value-default-on
  const valueOf = (radio) => native.getAttribute(radio, "value") ?? "on";

  class RadioNodeList extends bindings.interfaces.NodeList {
    constructor() { bindings.illegalConstructor(); }

    // https://html.spec.whatwg.org/multipage/common-dom-interfaces.html#dom-radionodelist-value
    get value() {
      const checked = radioButtons(this).find((radio) => native.hasAttribute(radio, "checked"));
      return checked === undefined ? "" : valueOf(checked);
    }

    set value(value) {
      const string = String(value);
      const radios = radioButtons(this);
      const chosen = radios.find((radio) => string === "on"
        ? valueOf(radio) === string
        : native.getAttribute(radio, "value") === string);
      if (chosen === undefined) return;
      // Setting a radio button's checkedness unchecks the others of its group.
      for (const radio of radios) {
        if (radio !== chosen) native.removeAttribute(radio, "checked");
      }
      native.setAttribute(chosen, "checked", "");
    }
  }
  Object.defineProperty(RadioNodeList.prototype, Symbol.toStringTag, {
    value: "RadioNodeList", configurable: true
  });

  // A live RadioNodeList over the handles `handlesOf` gives.
  bindings.radioNodeList = (handlesOf) =>
    bindings.legacyCollection(RadioNodeList.prototype, () => handlesOf().map(bindings.wrap), null);
  bindings.expose("RadioNodeList", RadioNodeList);
})
