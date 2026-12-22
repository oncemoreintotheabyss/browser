// The window's open(): the window open steps as far as parsing the URL, which throws a
// `SyntaxError` on failure. A page here has no other window to open, so it then opens none
// and returns null, as for a blocked popup. Defined only when the page gives a URL parser.
// https://html.spec.whatwg.org/multipage/nav-history-apis.html#dom-open
// https://html.spec.whatwg.org/multipage/nav-history-apis.html#window-open-steps
(function (native, bindings) {
  "use strict";

  if (!native.hasURLParsing()) return;

  Object.defineProperty(globalThis, "open", {
    // The target and features name a window to open, and none is.
    value: function open(url = "", target = "_blank", features = "") {
      const input = bindings.usvString(url);
      if (input !== "" && native.parseURL(input, native.documentBaseURL()).length === 0) {
        throw bindings.makeDOMException("SyntaxError", `"${input}" is not a valid URL`);
      }
      return null;
    },
    writable: true,
    configurable: true,
    enumerable: true
  });
})
