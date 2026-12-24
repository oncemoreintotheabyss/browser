// Unloading the window's document, as removing its iframe does: a `pagehide` that does not
// persist, then `unload`, at the window. The events' target is the window rather than the
// document HTML's legacy target override gives.
// https://html.spec.whatwg.org/multipage/document-lifecycle.html#unload-a-document
(function (native, bindings) {
  "use strict";

  bindings.unloadDocument = function () {
    const { Event, PageTransitionEvent } = bindings.interfaces;
    globalThis.dispatchEvent(bindings.trusted(new PageTransitionEvent("pagehide", { persisted: false })));
    globalThis.dispatchEvent(bindings.trusted(new Event("unload")));
    // The document's fetch group is terminated: its deferred fetches go out.
    // https://fetch.spec.whatwg.org/#concept-fetch-group-terminate
    bindings.processDeferredFetches?.();
  };
})
