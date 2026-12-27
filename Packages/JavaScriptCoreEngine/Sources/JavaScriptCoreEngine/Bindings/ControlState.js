// The value and checkedness of `input` and `textarea` elements, with their dirty flags. The DOM
// keeps neither, so they are kept here by handle: a control no script has changed follows its
// content attributes (its child text, for a textarea). The bindings are not told of every
// mutation, so a control's `checked` attribute is compared with the one it had at the last
// look, and the change steps run then for what changed (see Decisions).
// https://html.spec.whatwg.org/multipage/form-control-infrastructure.html#concept-fe-value
// https://html.spec.whatwg.org/multipage/form-control-infrastructure.html#concept-fe-checked
(function (native, bindings) {
  "use strict";

  const html = "http://www.w3.org/1999/xhtml";
  const isHTML = (handle, name) => native.namespaceURI(handle) === html && native.localName(handle) === name;

  // Each control's state once a script changed it or its group: the value and checkedness,
  // their dirty flags, and whether it had a `checked` attribute at the last look.
  const states = new Map();

  function stateOf(control) {
    let state = states.get(control);
    if (state === undefined) {
      const checked = native.hasAttribute(control, "checked");
      state = { value: null, dirtyValue: false, checkedness: checked, dirtyCheckedness: false, attribute: checked };
      states.set(control, state);
    }
    return state;
  }

  function rootOf(handle) {
    let node = handle;
    for (let parent = native.parent(node); parent !== null; parent = native.parent(node)) node = parent;
    return node;
  }

  // The radio buttons in `radio`'s group, `radio` among them, in tree order.
  // https://html.spec.whatwg.org/multipage/input.html#radio-button-group
  function groupOf(radio) {
    const name = native.getAttribute(radio, "name") ?? "";
    if (name === "") return [radio];
    const form = bindings.formOwner(radio);
    return native.getElementsByTagName(rootOf(radio), "input").filter((other) => other === radio ||
      (bindings.isRadioButton(other) && native.getAttribute(other, "name") === name
        && bindings.formOwner(other) === form));
  }

  bindings.radioGroup = groupOf;

  // A checkedness set to true unchecks the other radio buttons of the group.
  function uncheckOthers(control) {
    if (!bindings.isRadioButton(control)) return;
    for (const other of groupOf(control)) {
      if (other !== control) stateOf(other).checkedness = false;
    }
  }

  // The `checked` attribute's change steps for a control whose checkedness is not dirty.
  function followAttribute(control) {
    const state = stateOf(control);
    const attribute = native.hasAttribute(control, "checked");
    if (attribute === state.attribute) return;
    state.attribute = attribute;
    if (state.dirtyCheckedness) return;
    state.checkedness = attribute;
    if (attribute) uncheckOthers(control);
  }

  // A radio button no script has looked at is checked by its attribute, unless a later one in
  // its group also is: inserting that one unchecked the earlier.
  function isCheckedByParser(radio) {
    if (!native.hasAttribute(radio, "checked")) return false;
    const group = groupOf(radio);
    return !group.slice(group.indexOf(radio) + 1)
      .some((other) => !states.has(other) && native.hasAttribute(other, "checked"));
  }

  // The control and, for a radio button, the rest of its group, each with the state it had
  // from the parser once no script has looked at it, and following its attribute since.
  function lookAt(control) {
    if (!bindings.isRadioButton(control)) {
      followAttribute(control);
      return;
    }
    const group = groupOf(control);
    for (const radio of group) {
      if (!states.has(radio)) stateOf(radio).checkedness = isCheckedByParser(radio);
    }
    group.forEach(followAttribute);
  }

  bindings.checkedness = function (control) {
    lookAt(control);
    return stateOf(control).checkedness;
  };

  // https://html.spec.whatwg.org/multipage/input.html#dom-input-checked
  bindings.setCheckedness = function (control, checked) {
    lookAt(control);
    Object.assign(stateOf(control), { checkedness: checked, dirtyCheckedness: true });
    if (checked) uncheckOthers(control);
  };

  // A textarea's raw value: its child text content unless a script set it.
  // https://html.spec.whatwg.org/multipage/form-elements.html#concept-textarea-raw-value
  const rawValue = (textarea) => {
    const state = states.get(textarea);
    return state?.dirtyValue ? state.value : native.textContent(textarea) ?? "";
  };

  // A textarea's API value: its raw value with its newlines normalized.
  // https://html.spec.whatwg.org/multipage/form-elements.html#concept-textarea-api-value
  bindings.textareaValue = (textarea) => rawValue(textarea).replace(/\r\n?/g, "\n");

  // An input's value in the value mode: its sanitized `value` attribute unless a script set it.
  // https://html.spec.whatwg.org/multipage/input.html#dom-input-value-value
  bindings.inputValue = function (input) {
    const state = states.get(input);
    if (state?.dirtyValue) return state.value;
    return bindings.sanitizedInputValue(bindings.inputType(input), native.getAttribute(input, "value") ?? "");
  };

  bindings.setControlValue = function (control, value) {
    const sanitized = isHTML(control, "textarea") ? value
      : bindings.sanitizedInputValue(bindings.inputType(control), value);
    Object.assign(stateOf(control), { value: sanitized, dirtyValue: true });
  };

  // https://html.spec.whatwg.org/multipage/input.html#the-input-element:concept-form-reset-control
  // https://html.spec.whatwg.org/multipage/form-elements.html#the-textarea-element:concept-form-reset-control
  bindings.resetControl = function (control) {
    const state = stateOf(control);
    const checked = native.hasAttribute(control, "checked");
    Object.assign(state, {
      value: null, dirtyValue: false, checkedness: checked, dirtyCheckedness: false, attribute: checked
    });
    if (checked) uncheckOthers(control);
  };
})
