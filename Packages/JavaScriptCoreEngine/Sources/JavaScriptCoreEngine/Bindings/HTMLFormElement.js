// HTMLFormElement's submit(), requestSubmit(), and reset(), and the form submission algorithm:
// the `submit` event, unless submit() asked, then the entry list and its `formdata` event,
// then the navigation that sends the entries (FormNavigation.js). No constraint validation runs.
// https://html.spec.whatwg.org/multipage/forms.html#the-form-element
// https://html.spec.whatwg.org/multipage/form-control-infrastructure.html#form-submission-algorithm
(function (native, bindings) {
  "use strict";

  const node = (object) => bindings.handle(object);

  // The forms firing their `submit` event: their firing submission events flags.
  const firingSubmissionEvents = new Set();

  // Submits `form` from `submitter` (the form itself when no button submits it).
  bindings.submitForm = function (form, submitter, submittedFromSubmitMethod) {
    if (cannotNavigate(form) || bindings.isConstructingEntryList(form)) return;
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
      if (!continues || cannotNavigate(form)) return;
    }
    const entries = bindings.constructEntryList(form, submitter === form ? null : submitter);
    if (entries === null || cannotNavigate(form)) return;
    bindings.navigateForm(form, submitter, entries);
  };

  // https://html.spec.whatwg.org/multipage/links.html#cannot-navigate
  const cannotNavigate = (form) => bindings.detached || !native.isConnected(form) ||
    native.nodeDocument(form) !== native.document();

  // The forms being reset: their locked for reset flags.
  const lockedForReset = new Set();

  // Resets `form`: a cancelable `reset` event, then each control's reset algorithm.
  // https://html.spec.whatwg.org/multipage/forms.html#dom-form-reset
  // https://html.spec.whatwg.org/multipage/form-control-infrastructure.html#concept-form-reset
  bindings.resetForm = function (form) {
    if (lockedForReset.has(form)) return;
    lockedForReset.add(form);
    try {
      const event = new bindings.interfaces.Event("reset", { bubbles: true, cancelable: true });
      if (!bindings.wrap(form).dispatchEvent(bindings.trusted(event))) return;
      for (const control of bindings.formControls(form)) resetControl(control);
    } finally {
      lockedForReset.delete(form);
    }
  };

  // https://html.spec.whatwg.org/multipage/forms.html#category-reset
  function resetControl(control) {
    const name = native.localName(control);
    if (name === "select") bindings.resetSelect(control);
    else if (name === "input" || name === "textarea") bindings.resetControl(control);
  }

  // https://html.spec.whatwg.org/multipage/common-dom-interfaces.html#reflecting-content-attributes-in-idl-attributes
  function reflectString(prototype, property, attribute) {
    Object.defineProperty(prototype, property, {
      get() { return native.getAttribute(node(this), attribute) ?? ""; },
      set(value) { native.setAttribute(node(this), attribute, String(value)); },
      enumerable: true,
      configurable: true
    });
  }
  bindings.reflectString = reflectString;

  // An enumerated attribute's keyword, ASCII case-insensitively, or its default for a missing
  // or invalid value.
  function reflectEnumerated(prototype, property, attribute, keywords) {
    Object.defineProperty(prototype, property, {
      get() {
        const value = (native.getAttribute(node(this), attribute) ?? "").replace(/[A-Z]/g,
          (letter) => letter.toLowerCase());
        return keywords.includes(value) ? value : keywords[0];
      },
      set(value) { native.setAttribute(node(this), attribute, String(value)); },
      enumerable: true,
      configurable: true
    });
  }
  bindings.reflectEnumerated = reflectEnumerated;

  // https://html.spec.whatwg.org/multipage/form-control-infrastructure.html#attr-fs-enctype
  const encodingTypes = ["application/x-www-form-urlencoded", "multipart/form-data", "text/plain"];
  const controlsCollections = new WeakMap();

  class HTMLFormElement extends bindings.interfaces.HTMLElement {
    constructor() { bindings.illegalConstructor(); }

    // The document's URL when the attribute is missing or empty, else a reflected URL.
    // https://html.spec.whatwg.org/multipage/form-control-infrastructure.html#dom-fs-action
    get action() {
      const form = node(this);
      const value = native.getAttribute(form, "action") ?? "";
      if (value === "") return native.nodeURL(native.nodeDocument(form));
      return native.parseURL(value, native.nodeBaseURL(form))[0] ?? value;
    }
    set action(value) { native.setAttribute(node(this), "action", bindings.usvString(value)); }

    get noValidate() { return native.hasAttribute(node(this), "novalidate"); }
    set noValidate(value) {
      if (value) native.setAttribute(node(this), "novalidate", "");
      else native.removeAttribute(node(this), "novalidate");
    }

    // https://html.spec.whatwg.org/multipage/forms.html#dom-form-elements
    get elements() {
      if (!controlsCollections.has(this)) {
        controlsCollections.set(this, bindings.formControlsCollection(node(this)));
      }
      return controlsCollections.get(this);
    }

    // https://html.spec.whatwg.org/multipage/forms.html#dom-form-length
    get length() { return bindings.formControls(node(this)).length; }

    // https://html.spec.whatwg.org/multipage/forms.html#dom-form-submit
    submit() {
      bindings.submitForm(node(this), node(this), true);
    }

    reset() { bindings.resetForm(node(this)); }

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

  reflectString(HTMLFormElement.prototype, "acceptCharset", "accept-charset");
  reflectEnumerated(HTMLFormElement.prototype, "autocomplete", "autocomplete", ["on", "off"]);
  reflectEnumerated(HTMLFormElement.prototype, "enctype", "enctype", encodingTypes);
  reflectEnumerated(HTMLFormElement.prototype, "encoding", "enctype", encodingTypes);
  reflectEnumerated(HTMLFormElement.prototype, "method", "method", ["get", "post", "dialog"]);
  reflectString(HTMLFormElement.prototype, "name", "name");
  reflectString(HTMLFormElement.prototype, "rel", "rel");
  reflectString(HTMLFormElement.prototype, "target", "target");
  bindings.defineTokenList(HTMLFormElement.prototype, "relList", "rel", ["noopener", "noreferrer", "opener"]);
  bindings.expose("HTMLFormElement", HTMLFormElement);
})
