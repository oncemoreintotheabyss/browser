// HTMLElement's click(): a synthetic `click` at the element, and then, unless a listener
// canceled it, the activation behavior of the element or its nearest ancestor that has one.
// The only activation behavior so far is a submit button's, which submits its form owner
// (HTMLFormElement.js); an image button's selected coordinate is (0, 0), as for any click
// without a pointer. The event is an `Event`, as there is no `MouseEvent` yet, and an event a
// script dispatches itself activates nothing.
// https://html.spec.whatwg.org/multipage/interaction.html#dom-click
// https://dom.spec.whatwg.org/#eventtarget-activation-behavior
(function (native, bindings) {
  "use strict";

  // The elements whose click() is running: their click in progress flags.
  const clicking = new Set();

  // The element whose activation behavior a click at `target` runs, or null.
  function activationTarget(target) {
    for (let handle = target; handle !== null; handle = native.parent(handle)) {
      if (native.nodeType(handle) === 1 && bindings.isSubmitButton(handle)) return handle;
    }
    return null;
  }

  // https://html.spec.whatwg.org/multipage/form-elements.html#the-button-element:activation-behaviour
  // https://html.spec.whatwg.org/multipage/input.html#the-input-element:activation-behaviour
  function activate(button) {
    const form = bindings.formOwner(button);
    if (form !== null) bindings.submitForm(form, button, false);
  }

  bindings.click = function (element) {
    if (bindings.isDisabledFormControl(element) || clicking.has(element)) return;
    clicking.add(element);
    try {
      const event = new bindings.interfaces.Event("click", { bubbles: true, cancelable: true, composed: true });
      const target = activationTarget(element);
      if (bindings.wrap(element).dispatchEvent(event) && target !== null) activate(target);
    } finally {
      clicking.delete(element);
    }
  };
})
