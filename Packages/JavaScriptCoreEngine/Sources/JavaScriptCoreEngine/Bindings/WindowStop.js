// The window's stop(), and the fetches it ends: those of the window's document, and of the
// documents of its iframes. A script API joins the group for as long as its fetch is in
// flight. The document's own load is not stopped.
// https://html.spec.whatwg.org/multipage/nav-history-apis.html#dom-window-stop
// https://html.spec.whatwg.org/multipage/document-lifecycle.html#abort-a-document-and-its-descendants
(function (native, bindings) {
  "use strict";

  const stops = new Set();

  // Has `stop` called when the document's fetches are stopped, once, unless the function this
  // returns was called first.
  bindings.joinFetchGroup = function (stop) {
    const member = { stop };
    stops.add(member);
    return () => { stops.delete(member); };
  };

  bindings.stopFetches = function () {
    const members = [...stops];
    stops.clear();
    for (const { stop } of members) stop();
  };

  Object.defineProperty(globalThis, "stop", {
    value: function stop() {
      native.stopChildWindows();
      bindings.stopFetches();
    },
    writable: true,
    configurable: true,
    enumerable: true
  });
})
