// HTMLFormElement's submit() and requestSubmit(), and the form submission algorithm up to
// building the form's entry list: the `submit` event, unless submit() asked, then the entry
// list and its `formdata` event. The navigation that would send the entries is not made yet
// (#2276), and no constraint validation runs.
// https://html.spec.whatwg.org/multipage/forms.html#the-form-element
// https://html.spec.whatwg.org/multipage/form-control-infrastructure.html#form-submission-algorithm
(function (native, bindings) {
  "use strict";

  const node = (object) => bindings.handle(object);

  // The forms firing their `submit` event: their firing submission events flags.
  const firingSubmissionEvents = new Set();

  // Submits `form` from `submitter` (the form itself when no button submits it).
  bindings.submitForm = function (form, submitter, submittedFromSubmitMethod) {
    if (!native.isConnected(form)) return;
    if (!submittedFromSubmitMethod) {
      if (firingSubmissionEvents.has(form)) return;
      firingSubmissionEvents.add(form);
      const submitterButton = submitter === form ? null : bindings.wrap(submitter);
      const event = new bindings.interfaces.SubmitEvent("submit", {
        bubbles: true, cancelable: true, submitter: submitterButton
      });
      let continues;
      try {
        continues = bindings.wrap(form).dispatchEvent(bindings.trusted(event));
      } finally {
        firingSubmissionEvents.delete(form);
      }
      if (!continues) return;
    }
    bindings.constructEntryList(form, submitter === form ? null : submitter);
  };

  class HTMLFormElement extends bindings.interfaces.HTMLElement {
    constructor() { bindings.illegalConstructor(); }

    // https://html.spec.whatwg.org/multipage/forms.html#dom-form-submit
    submit() {
      bindings.submitForm(node(this), node(this), true);
    }

    // https://html.spec.whatwg.org/multipage/forms.html#dom-form-requestsubmit
    requestSubmit(submitter = null) {
      const form = node(this);
      let from = form;
      if (submitter !== null && submitter !== undefined) {
        if (!(submitter instanceof bindings.interfaces.HTMLElement)) {
          throw new TypeError("The submitter is not an HTMLElement");
        }
        from = node(submitter);
        if (!bindings.isSubmitButton(from)) throw new TypeError("The submitter is not a submit button");
        if (bindings.formOwner(from) !== form) {
          throw bindings.makeDOMException("NotFoundError", "The submitter is not in the form");
        }
      }
      bindings.submitForm(form, from, false);
    }
  }
  Object.defineProperty(HTMLFormElement.prototype, Symbol.toStringTag, {
    value: "HTMLFormElement", configurable: true
  });

  bindings.defineTokenList(HTMLFormElement.prototype, "relList", "rel");
  bindings.expose("HTMLFormElement", HTMLFormElement);
})
