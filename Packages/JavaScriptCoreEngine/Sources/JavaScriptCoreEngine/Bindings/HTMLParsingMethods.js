// HTML parsing methods: Element's setHTML() and setHTMLUnsafe(), the insertion methods
// appendHTML() to replaceWithHTML() and their unsafe forms, and Document's static
// parseHTML() and parseHTMLUnsafe(), which parse with the HTML parser and, given a sanitizer
// (and always, for the safe ones), sanitize as they parse. The safe methods need the page's
// sanitizer configurations (Sanitizer.js); the unsafe ones parse without a sanitizer when the
// page has none. The markup's scripts run once inserted only when an unsafe method's options
// say `runScripts`, or the TrustedHTMLParserOptions it is given do.
// https://html.spec.whatwg.org/#html-parsing-and-insertion-methods
(function (native, bindings) {
  "use strict";

  const { CharacterData, Element, Document } = bindings.interfaces;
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
  function sanitizerFor(givenOptions, safe) {
    const trusted = bindings.trustedTypes?.parserOptionsOf(givenOptions);
    const options = trusted === undefined ? givenOptions : { sanitizer: trusted.sanitizer ?? undefined };
    if (parserSanitizer !== undefined) return parserSanitizer(options, safe);
    if (options !== undefined && options !== null && typeof options !== "object" && typeof options !== "function") {
      throw new TypeError("Not a dictionary");
    }
    if (safe || (options !== undefined && options !== null && options.sanitizer !== undefined)) {
      throw new TypeError("Sanitizers are not supported");
    }
    return null;
  }

  // Whether the options run the markup's scripts once they are inserted: never for a safe
  // method, and as a TrustedHTMLParserOptions or the dictionary's `runScripts` says for an
  // unsafe one. The options are already known to be a dictionary.
  function runScriptsFor(options, safe) {
    if (safe || options === undefined || options === null) return false;
    const trusted = bindings.trustedTypes?.parserOptionsOf(options);
    return trusted === undefined ? Boolean(options.runScripts) : trusted.runScripts;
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
    const sanitizer = sanitizerFor(options, false);
    native.setHTML(element, markup, sanitizer, runScriptsFor(options, false));
  });

  function hierarchyRequestError(message) {
    return bindings.makeDOMException("HierarchyRequestError", message);
  }

  function isHTMLElement(node, localName) {
    return node.nodeType === 1 && node.localName === localName && node.namespaceURI === htmlNamespace;
  }

  // Target for HTML insertion: a template's contents, or the element itself.
  // https://html.spec.whatwg.org/#target-for-html-insertion
  function insertionTarget(element) {
    return isHTMLElement(element, "template") ? element.content : element;
  }

  // Parent for HTML insertion: the node's parent, when it is an element other than a
  // template or a fragment with a host; null when it has none.
  // https://html.spec.whatwg.org/#parent-for-html-insertion
  function insertionParent(node) {
    const parent = node.parentNode;
    if (parent === null) return null;
    if (isHTMLElement(parent, "template")) throw hierarchyRequestError("The parent is a template");
    if (parent.nodeType === 1) return parent;
    if (parent.nodeType === 11 && native.fragmentHost(bindings.handle(parent)) !== null) return parent;
    throw hierarchyRequestError("The parent is not an element");
  }

  // Parser context element: a fragment's host, or the target itself.
  // https://html.spec.whatwg.org/#parser-context-element
  function parserContext(target) {
    if (target.nodeType !== 11) return target;
    return bindings.wrap(native.fragmentHost(bindings.handle(target)));
  }

  // Parse HTML for insertion: the fragment `markup` parses to in the target's context, or
  // null when a safe method's context is a script. It is parsed into a shallow copy of the
  // context, as insertAdjacentHTML() does, so the context itself does not change.
  // https://html.spec.whatwg.org/#parse-html-for-insertion
  function parseForInsertion(target, markup, options, safe) {
    const context = parserContext(target);
    if (safe && isScript(context)) return null;
    const sanitizer = sanitizerFor(options, safe);
    const copy = context.cloneNode(false);
    native.setHTML(bindings.handle(copy), markup, sanitizer, runScriptsFor(options, safe));
    const parsed = insertionTarget(copy);
    const fragment = context.ownerDocument.createDocumentFragment();
    while (parsed.firstChild !== null) fragment.appendChild(parsed.firstChild);
    return fragment;
  }
  // For the outerHTML setter given parser options by a Trusted Types policy.
  bindings.parseHTMLForInsertion = (context, markup, options) => parseForInsertion(context, markup, options, false);

  // Filter and pre-insert HTML.
  // https://html.spec.whatwg.org/#filter-and-pre-insert-html
  function preInsert(parent, child, markup, options, safe) {
    if (isHTMLElement(parent, "html")) throw hierarchyRequestError("The parent is an html element");
    const fragment = parseForInsertion(parent, markup, options, safe);
    if (fragment !== null) parent.insertBefore(fragment, child);
  }

  // Filter and replace with HTML.
  // https://html.spec.whatwg.org/#filter-and-replace-with-html
  function replaceWith(parent, node, markup, options, safe) {
    if (isHTMLElement(parent, "html")) throw hierarchyRequestError("The parent is an html element");
    const fragment = parseForInsertion(parent, markup, options, safe);
    if (fragment !== null) parent.replaceChild(fragment, node);
  }

  // Element's appendHTML() and prependHTML(), and their unsafe forms, which insert into the
  // element (or its template contents) at the end or the start.
  // https://html.spec.whatwg.org/#dom-element-appendhtml
  function defineTargetInsertion(name, safe, atStart) {
    if (safe && parserSanitizer === undefined) return;
    operation(Element.prototype, name, {
      [name](html, options = {}) {
        needs(arguments, name);
        const markup = `${html}`;
        const target = insertionTarget(this);
        preInsert(target, atStart ? target.firstChild : null, markup, options, safe);
      },
    }[name]);
  }
  defineTargetInsertion("appendHTML", true, false);
  defineTargetInsertion("prependHTML", true, true);
  defineTargetInsertion("appendHTMLUnsafe", false, false);
  defineTargetInsertion("prependHTMLUnsafe", false, true);

  // NonDocumentTypeChildNode's beforeHTML(), afterHTML(), and replaceWithHTML(), and their
  // unsafe forms, which parse in the parent's context and insert beside the node or in its
  // place; with no parent they do nothing.
  // https://html.spec.whatwg.org/#dom-nondocumenttypechildnode-beforehtml
  function defineSiblingInsertion(name, safe, insert) {
    if (safe && parserSanitizer === undefined) return;
    const body = {
      [name](html, options = {}) {
        needs(arguments, name);
        const markup = `${html}`;
        const parent = insertionParent(this);
        if (parent === null) return;
        insert(parent, this, markup, options, safe);
      },
    }[name];
    operation(Element.prototype, name, body);
    operation(CharacterData.prototype, name, body);
  }
  const before = (parent, node, ...rest) => preInsert(parent, node, ...rest);
  const after = (parent, node, ...rest) => preInsert(parent, node.nextSibling, ...rest);
  defineSiblingInsertion("beforeHTML", true, before);
  defineSiblingInsertion("afterHTML", true, after);
  defineSiblingInsertion("replaceWithHTML", true, replaceWith);
  defineSiblingInsertion("beforeHTMLUnsafe", false, before);
  defineSiblingInsertion("afterHTMLUnsafe", false, after);
  defineSiblingInsertion("replaceWithHTMLUnsafe", false, replaceWith);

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
