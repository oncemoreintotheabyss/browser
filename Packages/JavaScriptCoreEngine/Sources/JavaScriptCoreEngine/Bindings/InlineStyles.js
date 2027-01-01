// The events of a `style` element, which the native side (DOMBindings+InlineStyles.swift)
// queues each time the element's style block is updated.
(function (native, bindings) {
  "use strict";

  // Fires `load`, or `error` when the page's Content Security Policy blocked the sheet.
  // https://html.spec.whatwg.org/multipage/semantics.html#update-a-style-block
  bindings.fireStyleEvent = function (handle, type) {
    bindings.wrap(handle).dispatchEvent(bindings.trusted(new bindings.interfaces.Event(type)));
  };
})
