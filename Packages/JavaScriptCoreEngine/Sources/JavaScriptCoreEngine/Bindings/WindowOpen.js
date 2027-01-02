// The window's open() and close(), and its closed and opener. open() runs the window open
// steps, without reading the features: it parses the URL, which throws a `SyntaxError` on
// failure, and navigates the window the target chooses, a new one if there is none, to it
// unless it is empty. Defined only when the page gives a URL parser.
// https://html.spec.whatwg.org/multipage/nav-history-apis.html#dom-open
// https://html.spec.whatwg.org/multipage/nav-history-apis.html#window-open-steps
(function (native, bindings) {
  "use strict";

  // https://html.spec.whatwg.org/multipage/nav-history-apis.html#dom-opener
  Object.defineProperty(globalThis, "opener", {
    value: bindings.openerWindow ?? null, writable: true, enumerable: true, configurable: true
  });

  // A window is closed once it is detached: closed, or its iframe removed.
  // https://html.spec.whatwg.org/multipage/nav-history-apis.html#dom-window-closed
  Object.defineProperty(globalThis, "closed", {
    get() { return bindings.detached === true; },
    enumerable: true,
    configurable: true
  });

  // Only an auxiliary window closes; for any other, close() does nothing.
  // https://html.spec.whatwg.org/multipage/nav-history-apis.html#dom-window-close
  Object.defineProperty(globalThis, "close", {
    value: function close() { native.closeWindow(); },
    writable: true,
    configurable: true,
    enumerable: true
  });

  if (!native.hasURLParsing()) return;

  Object.defineProperty(globalThis, "open", {
    value: function open(url = "", target = "_blank", features = "") {
      const input = bindings.usvString(url);
      const name = `${target}` || "_blank";
      let parsed = "";
      if (input !== "") {
        const result = native.parseURL(input, native.documentBaseURL());
        if (result.length === 0) {
          throw bindings.makeDOMException("SyntaxError", `"${input}" is not a valid URL`);
        }
        parsed = result[0];
      }
      return native.navigateTarget(name, false, parsed);
    },
    writable: true,
    configurable: true,
    enumerable: true
  });
})
