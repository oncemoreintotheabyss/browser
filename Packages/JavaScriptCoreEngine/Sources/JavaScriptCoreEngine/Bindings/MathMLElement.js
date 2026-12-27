// MathMLElement: every element in the MathML namespace. Only the members it shares with
// HTMLElement through HTMLOrSVGElement are there.
// https://w3c.github.io/mathml-core/#dom-and-javascript
(function (native, bindings) {
  "use strict";

  class MathMLElement extends bindings.interfaces.Element {
    constructor() { bindings.illegalConstructor(); }
  }

  bindings.expose("MathMLElement", MathMLElement);
})
