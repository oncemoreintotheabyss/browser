// HTML parsing methods: Element's setHTML() and setHTMLUnsafe(), and Document's static
// parseHTML() and parseHTMLUnsafe(), which parse with the HTML parser and, given a sanitizer
// (and always, for the safe ones), sanitize as they parse. The safe methods need the page's
// sanitizer configurations (Sanitizer.js); the unsafe ones parse without a sanitizer when the
// page has none. Scripts the markup holds never run (`runScripts` is not read yet).
// https://html.spec.whatwg.org/#html-parsing-and-insertion-methods
(function (native, bindings) {
  "use strict";

  const { Element, Document } = bindings.interfaces;
  const htmlNamespace = "http://www.w3.org/1999/xhtml";
  const svgNamespace = "http://www.w3.org/2000/svg";
  const parserSanitizer = bindings.parserSanitizer;

  // Defines an operation: enumerable, as Web IDL's are.
  function operation(target, name, body) {
    Object.defineProperty(target, name, {
      value: body, writable: true, enumerable: true, configurable: true,
    });
  }

  function needs(args, name) {
    if (args.length < 1) throw new TypeError(`${name} needs 1 argument`);
  }

  // The parser sanitizer configuration the options give, or null; with no sanitizers on the
  // page, an unsafe method given none parses as it is, and any other call throws.
  function sanitizerFor(options, safe) {
    if (parserSanitizer !== undefined) return parserSanitizer(options, safe);
    if (options !== undefined && options !== null && typeof options !== "object" && typeof options !== "function") {
      throw new TypeError("Not a dictionary");
    }
    if (safe || (options !== undefined && options !== null && options.sanitizer !== undefined)) {
      throw new TypeError("Sanitizers are not supported");
    }
    return null;
  }

  // Whether `element` is an HTML or SVG script, which a safe method leaves alone.
  function isScript(element) {
    const namespace = element.namespaceURI;
    return element.localName === "script" && (namespace === htmlNamespace || namespace === svgNamespace);
  }

  // https://html.spec.whatwg.org/#dom-element-sethtml
  if (parserSanitizer !== undefined) {
    operation(Element.prototype, "setHTML", function setHTML(html, options = {}) {
      const element = bindings.handle(this);
      needs(arguments, "setHTML");
      const markup = `${html}`;
      if (isScript(this)) return;
      native.setHTML(element, markup, parserSanitizer(options, true));
    });
  }

  // https://html.spec.whatwg.org/#dom-element-sethtmlunsafe
  operation(Element.prototype, "setHTMLUnsafe", function setHTMLUnsafe(html, options = {}) {
    const element = bindings.handle(this);
    needs(arguments, "setHTMLUnsafe");
    const markup = `${html}`;
    native.setHTML(element, markup, sanitizerFor(options, false));
  });

  // https://html.spec.whatwg.org/#dom-parsehtml
  if (parserSanitizer !== undefined) {
    operation(Document, "parseHTML", function parseHTML(html, options = {}) {
      needs(arguments, "parseHTML");
      const markup = `${html}`;
      return bindings.wrap(native.parseHTMLDocument(markup, parserSanitizer(options, true)));
    });
  }

  // https://html.spec.whatwg.org/#dom-parsehtmlunsafe
  operation(Document, "parseHTMLUnsafe", function parseHTMLUnsafe(html, options = {}) {
    needs(arguments, "parseHTMLUnsafe");
    const markup = `${html}`;
    return bindings.wrap(native.parseHTMLDocument(markup, sanitizerFor(options, false)));
  });
})
