// The CSS namespace's supports(), answered by the page's style engine. A realm whose page
// has no style declarations has no CSS namespace.
// https://drafts.csswg.org/css-conditional-3/#the-css-namespace
(function (native, bindings) {
  "use strict";

  if (!native.hasStyleDeclarations()) return;

  const CSS = {
    // Its length is the shorter overload's, 1.
    supports(conditionTextOrProperty) {
      if (arguments.length === 0) throw new TypeError("CSS.supports needs an argument");
      if (arguments.length === 1) return native.supportsCondition(String(conditionTextOrProperty));
      return native.supportsProperty(String(conditionTextOrProperty), String(arguments[1]));
    }
  };
  for (const name of Object.keys(CSS)) {
    Object.defineProperty(CSS, name, { enumerable: true });
  }
  Object.defineProperty(CSS, Symbol.toStringTag, { value: "CSS", configurable: true });

  // https://webidl.spec.whatwg.org/#es-namespaces
  Object.defineProperty(globalThis, "CSS", { value: CSS, writable: true, configurable: true });
})
