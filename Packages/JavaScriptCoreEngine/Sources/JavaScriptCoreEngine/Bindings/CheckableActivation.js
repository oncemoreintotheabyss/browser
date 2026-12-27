// The activation of checkboxes and radio buttons: before a `click` is dispatched, the legacy
// pre-activation behavior checks the control (or, for a checkbox, unchecks it); a canceled
// click undoes that, and one that is not fires `input` and `change` at a connected control
// whose checkedness changed.
// https://html.spec.whatwg.org/multipage/input.html#checkbox-state-(type=checkbox)
// https://html.spec.whatwg.org/multipage/input.html#radio-button-state-(type=radio)
// https://dom.spec.whatwg.org/#eventtarget-legacy-pre-activation-behavior
(function (native, bindings) {
  "use strict";

  const html = "http://www.w3.org/1999/xhtml";

  // Whether the element is an input in the Checkbox or Radio Button state.
  bindings.isCheckable = (handle) => native.namespaceURI(handle) === html && native.localName(handle) === "input" &&
    ["checkbox", "radio"].includes(bindings.inputType(handle));

  // Runs the legacy pre-activation behavior of `input`, and gives what its activation and
  // canceled activation need: what it changed, and how to undo it.
  bindings.preActivateCheckable = function (input) {
    const wasChecked = bindings.checkedness(input);
    const wasIndeterminate = bindings.isIndeterminate(input);
    if (bindings.isRadioButton(input)) {
      const previous = bindings.radioGroup(input).find((radio) => radio !== input && bindings.checkedness(radio));
      bindings.setCheckedness(input, true);
      return {
        changed: !wasChecked,
        undo() {
          if (wasChecked) return;
          bindings.setCheckedness(input, false);
          if (previous !== undefined && bindings.radioGroup(input).includes(previous)) {
            bindings.setCheckedness(previous, true);
          }
        }
      };
    }
    bindings.setCheckedness(input, !wasChecked);
    bindings.setIndeterminate(input, false);
    return {
      changed: true,
      undo() {
        bindings.setCheckedness(input, wasChecked);
        bindings.setIndeterminate(input, wasIndeterminate);
      }
    };
  };

  // Fires `input` and `change` at a connected control whose checkedness the click changed.
  bindings.activateCheckable = function (input, preActivation) {
    if (!native.isConnected(input) || !preActivation.changed) return;
    const element = bindings.wrap(input);
    const inputEvent = new bindings.interfaces.Event("input", { bubbles: true, composed: true });
    element.dispatchEvent(bindings.trusted(inputEvent));
    element.dispatchEvent(bindings.trusted(new bindings.interfaces.Event("change", { bubbles: true })));
  };
})
