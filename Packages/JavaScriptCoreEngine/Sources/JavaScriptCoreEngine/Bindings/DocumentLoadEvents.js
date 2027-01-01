// The events of the document's loading, which the page has fired: `readystatechange` and
// `DOMContentLoaded` at the document, `load` and `pageshow` at the window with the document
// as their target.
// https://html.spec.whatwg.org/multipage/parsing.html#the-end
(function (native, bindings) {
  "use strict";

  const fire = (target, event, targetOverride) =>
    bindings.runTaskSteps(bindings.dispatchSteps(target, bindings.trusted(event), targetOverride));

  bindings.fireReadyStateChange = function () {
    fire(document, new bindings.interfaces.Event("readystatechange"));
  };

  bindings.fireDOMContentLoaded = function () {
    fire(document, new bindings.interfaces.Event("DOMContentLoaded", { bubbles: true }));
  };

  bindings.fireWindowLoad = function () {
    const { Event, PageTransitionEvent } = bindings.interfaces;
    fire(globalThis, new Event("load"), document);
    fire(globalThis, new PageTransitionEvent("pageshow", { persisted: false }), document);
  };
})
