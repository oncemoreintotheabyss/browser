// FormDataEvent, which a form fires as its entry list is built (FormEntryList.js).
// https://html.spec.whatwg.org/multipage/form-control-infrastructure.html#the-formdataevent-interface
(function (native, bindings) {
  "use strict";

  class FormDataEvent extends bindings.interfaces.Event {
    #formData;

    constructor(type, init) {
      if (arguments.length < 2) throw new TypeError("FormDataEvent needs a type and an init");
      const formData = (init ?? {}).formData;
      if (formData === undefined) throw new TypeError("FormDataEvent's init needs a formData");
      if (bindings.formDataEntries(formData) === undefined) throw new TypeError("formData is not a FormData");
      super(type, init);
      this.#formData = formData;
    }

    get formData() { return this.#formData; }
  }
  Object.defineProperty(FormDataEvent.prototype, Symbol.toStringTag, {
    value: "FormDataEvent", configurable: true
  });

  bindings.expose("FormDataEvent", FormDataEvent);
})
