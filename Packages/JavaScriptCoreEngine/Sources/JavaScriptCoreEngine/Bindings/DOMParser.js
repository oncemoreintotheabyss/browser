// DOMParser: HTML through the HTML parser, and the XML types through the XML parser, a
// document that is not well-formed becoming one with only a `parsererror` element.
// https://html.spec.whatwg.org/multipage/dynamic-markup-insertion.html#dom-parsing-and-serialization
(function (native, bindings) {
  "use strict";

  // https://html.spec.whatwg.org/multipage/dynamic-markup-insertion.html#domparsersupportedtype
  const xmlTypes = ["text/xml", "application/xml", "application/xhtml+xml", "image/svg+xml"];

  class DOMParser {
    parseFromString(string, type) {
      if (arguments.length < 2) throw new TypeError("parseFromString needs 2 arguments");
      const contentType = String(type);
      if (contentType === "text/html") return bindings.wrap(native.parseHTMLDocument(String(string)));
      if (!xmlTypes.includes(contentType)) {
        throw new TypeError(`${contentType} is not a DOMParserSupportedType`);
      }
      return bindings.wrap(native.parseXMLDocument(String(string), contentType));
    }
  }

  bindings.expose("DOMParser", DOMParser);
})
