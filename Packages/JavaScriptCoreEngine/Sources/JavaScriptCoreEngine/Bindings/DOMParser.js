// DOMParser, for HTML only: the XML types need an XML parser, which the page does not have.
// https://html.spec.whatwg.org/multipage/dynamic-markup-insertion.html#dom-parsing-and-serialization
(function (native, bindings) {
  "use strict";

  class DOMParser {
    parseFromString(string, type) {
      if (String(type) !== "text/html") {
        throw bindings.makeDOMException("NotSupportedError", "Only text/html can be parsed.");
      }
      return bindings.wrap(native.parseHTMLDocument(String(string)));
    }
  }

  bindings.expose("DOMParser", DOMParser);
})
