// SVGElement: every element in the SVG namespace. Only the members it shares with HTMLElement
// through HTMLOrSVGElement are there; SVG's own are not.
// https://svgwg.org/svg2-draft/types.html#InterfaceSVGElement
(function (native, bindings) {
  "use strict";

  class SVGElement extends bindings.interfaces.Element {
    constructor() { bindings.illegalConstructor(); }
  }

  bindings.expose("SVGElement", SVGElement);
})
