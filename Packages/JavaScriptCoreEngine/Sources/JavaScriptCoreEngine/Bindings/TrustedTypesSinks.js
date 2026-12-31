// Trusted Types' injection sinks: each one the bindings have takes its trusted type, or a
// string the default policy turns into one, when the page's Content Security Policy
// requires trusted types for scripts (`require-trusted-types-for 'script'`); otherwise a
// string is a violation, which blocks unless the policy only reports. Each sink wraps the
// member that does the work, so it loads after every interface it wraps.
// https://w3c.github.io/trusted-types/dist/spec/#enforcement-in-sinks
(function (native, bindings) {
  "use strict";

  const { isTrusted, dataOf, attributeType, defaultPolicyValue } = bindings.trustedTypes;
  const htmlNamespace = "http://www.w3.org/1999/xhtml";
  const svgNamespace = "http://www.w3.org/2000/svg";

  // Get Trusted Type compliant string: `input`'s data when it is an `expectedType`, else the
  // string `stringify` makes of it, run through the default policy when trusted types are
  // required, and checked against the policy when that gives nothing.
  // https://w3c.github.io/trusted-types/dist/spec/#get-trusted-type-compliant-string-algorithm
  function compliantString(expectedType, input, sink, stringify = String) {
    if (isTrusted(input, expectedType)) return dataOf(input);
    const value = stringify(input);
    if (!native.trustedTypesRequired(true)) return value;
    const converted = defaultPolicyValue(expectedType, value, sink);
    if (converted !== null) return converted;
    const check = native.trustedTypesSinkTypeMismatch(sink, value);
    bindings.reportViolations(check.violations);
    if (check.blocked) throw new TypeError(`${sink} requires a ${expectedType}`);
    return value;
  }

  // While a sink that has already checked its value hands it on to a member that is a sink
  // too (`srcdoc` to `setAttribute()`, `text` to `textContent`), the second does not check
  // it again.
  let checked = false;
  function alreadyChecked(body) {
    const outer = checked;
    checked = true;
    try {
      return body();
    } finally {
      checked = outer;
    }
  }

  // Wraps the setter of `name` on `prototype`, when it has one, so that it checks its value,
  // and hands `noteVerified` the object and the checked value before setting it.
  function wrapSetter(prototype, name, expectedType, sink, options = {}) {
    const descriptor = Object.getOwnPropertyDescriptor(prototype, name);
    if (descriptor === undefined || descriptor.set === undefined) return;
    const original = descriptor.set;
    Object.defineProperty(prototype, name, {
      ...descriptor,
      set: {
        [name](value) {
          if (checked) return Reflect.apply(original, this, [value]);
          const verified = compliantString(expectedType, value, sink, options.stringify);
          options.noteVerified?.(this, verified);
          return alreadyChecked(() => Reflect.apply(original, this, [verified]));
        },
      }[name],
    });
  }

  // Wraps the method `name` on `target`, so that its argument at `index` is checked.
  function wrapMethod(target, name, index, expectedType, sink) {
    const original = target[name];
    if (typeof original !== "function") return;
    const wrapper = {
      [name](...args) {
        if (!checked && args.length > index) {
          args[index] = compliantString(expectedType, args[index], sink);
        }
        return alreadyChecked(() => Reflect.apply(original, this, args));
      },
    }[name];
    Object.defineProperty(wrapper, "length", { value: original.length });
    Object.defineProperty(target, name, {
      ...Object.getOwnPropertyDescriptor(target, name),
      value: wrapper,
    });
  }

  const {
    setHTMLUnsafeOptions, parserOptionsArgument, makeParserOptions, parserOptionsOf, defaultParserOptionsCallback
  } = bindings.trustedTypes;

  // A parser options mismatch: reported, and a TypeError unless the policy only reports.
  function parserOptionsMismatch(sink, input) {
    const check = native.trustedTypesSinkTypeMismatch(sink, "");
    bindings.reportViolations(check.violations);
    if (check.blocked) throw new TypeError(`${sink} requires TrustedHTMLParserOptions`);
    return input;
  }

  // Whether SetHTMLUnsafeOptions need vetting: they run scripts or give a sanitizer that is
  // not an empty SanitizerConfig.
  // https://w3c.github.io/trusted-types/dist/spec/#needs-vetting
  function needsVetting(options) {
    if (options.runScripts === true) return true;
    const sanitizer = options.sanitizer;
    if (sanitizer === undefined) return false;
    const isEmptyConfig = typeof sanitizer === "object" && sanitizer !== null &&
      !(sanitizer instanceof (bindings.interfaces.Sanitizer ?? class {})) &&
      Object.keys(sanitizer).length === 0;
    return !isEmptyConfig;
  }

  // Get Trusted Type compliant parser options: a TrustedHTMLParserOptions as it is, and
  // otherwise, when trusted types are required, the default policy's createParserOptions
  // vets the options; options that need vetting without it are a mismatch. A method whose
  // options have no `runScripts` (Document's parseHTMLUnsafe()) ignores it.
  // https://w3c.github.io/trusted-types/dist/spec/#get-trusted-type-compliant-parser-options
  function compliantParserOptions(input, sink, { defaults = {}, hasRunScripts = true } = {}) {
    if (parserOptionsOf(input) !== undefined) return input;
    if (!native.trustedTypesRequired(true)) return input;
    const options = setHTMLUnsafeOptions(input);
    if (!hasRunScripts) delete options.runScripts;
    const callback = defaultParserOptionsCallback();
    if (callback === undefined) return needsVetting(options) ? parserOptionsMismatch(sink, input) : input;
    // The sink's own defaults, such as createContextualFragment()'s runScripts, are not the
    // author's, so they need no vetting, but the policy sees them.
    const argument = parserOptionsArgument({ ...defaults, ...options });
    const value = callback.call(undefined, argument, "TrustedHTMLParserOptions", sink);
    if (value === null || value === undefined) return parserOptionsMismatch(sink, input);
    return makeParserOptions(value);
  }

  // Wraps the HTML parsing method `name` on `target`, whose markup and options are checked
  // together: get Trusted Type compliant input. Options a policy made let any string through.
  // https://w3c.github.io/trusted-types/dist/spec/#get-trusted-type-compliant-input-algorithm
  function wrapParsingMethod(target, name, sink, hasRunScripts = true) {
    const original = target[name];
    if (typeof original !== "function") return;
    const wrapper = {
      [name](...args) {
        if (checked || args.length < 1) return alreadyChecked(() => Reflect.apply(original, this, args));
        const options = compliantParserOptions(args[1], sink, { hasRunScripts });
        const html = parserOptionsOf(options) !== undefined
          ? (isTrusted(args[0], "TrustedHTML") ? dataOf(args[0]) : `${args[0]}`)
          : compliantString("TrustedHTML", args[0], sink);
        return alreadyChecked(() => Reflect.apply(original, this, [html, options]));
      },
    }[name];
    Object.defineProperty(wrapper, "length", { value: original.length });
    Object.defineProperty(target, name, {
      ...Object.getOwnPropertyDescriptor(target, name),
      value: wrapper,
    });
  }

  const { Element, Attr, DOMParser, HTMLIFrameElement, HTMLScriptElement } = bindings.interfaces;
  const nullIsEmpty = (value) => (value === null ? "" : String(value));

  wrapMethod(DOMParser.prototype, "parseFromString", 0, "TrustedHTML", "DOMParser parseFromString");

  // The unsafe parsing methods before their sinks are wrapped, which innerHTML and
  // insertAdjacentHTML() parse with when the default policy gives them parser options.
  const parsingMethods = {};
  for (const name of ["setHTMLUnsafe", "appendHTMLUnsafe", "prependHTMLUnsafe", "beforeHTMLUnsafe", "afterHTMLUnsafe"]) {
    parsingMethods[name] = Element.prototype[name];
  }

  // Get Trusted Type compliant input for a sink that takes no options: in an HTML document,
  // the default policy's parser options, with the markup as it is, when it gives some, and
  // otherwise the compliant string.
  // https://w3c.github.io/trusted-types/dist/spec/#get-trusted-type-compliant-input-algorithm
  function legacyCompliantInput(document, input, sink, stringify, defaults = {}) {
    if (document !== null && document.contentType === "text/html") {
      const options = compliantParserOptions(undefined, sink, { defaults });
      if (parserOptionsOf(options) !== undefined) {
        return { html: isTrusted(input, "TrustedHTML") ? dataOf(input) : stringify(input), options };
      }
    }
    return { html: compliantString("TrustedHTML", input, sink, stringify) };
  }

  const innerHTMLDescriptor = Object.getOwnPropertyDescriptor(Element.prototype, "innerHTML");
  Object.defineProperty(Element.prototype, "innerHTML", {
    ...innerHTMLDescriptor,
    set: function innerHTML(value) {
      if (checked) return Reflect.apply(innerHTMLDescriptor.set, this, [value]);
      const input = legacyCompliantInput(this.ownerDocument, value, "Element innerHTML", nullIsEmpty);
      if (input.options === undefined) {
        return alreadyChecked(() => Reflect.apply(innerHTMLDescriptor.set, this, [input.html]));
      }
      return alreadyChecked(() => Reflect.apply(parsingMethods.setHTMLUnsafe, this, [input.html, input.options]));
    },
  });

  // outerHTML with parser options parses in its parent's context as the unsafe insertion
  // methods do, and otherwise as it always does.
  const outerHTMLDescriptor = Object.getOwnPropertyDescriptor(Element.prototype, "outerHTML");
  Object.defineProperty(Element.prototype, "outerHTML", {
    ...outerHTMLDescriptor,
    set: function outerHTML(value) {
      if (checked) return Reflect.apply(outerHTMLDescriptor.set, this, [value]);
      const input = legacyCompliantInput(this.ownerDocument, value, "Element outerHTML", nullIsEmpty);
      if (input.options === undefined) {
        return alreadyChecked(() => Reflect.apply(outerHTMLDescriptor.set, this, [input.html]));
      }
      return alreadyChecked(() => bindings.replaceWithMarkup(
        this, (context) => bindings.parseHTMLForInsertion(context, input.html, input.options)));
    },
  });

  // createContextualFragment() with parser options parses with them, its scripts running
  // only when they say so; otherwise its scripts run once inserted, as they always do.
  const { Range } = bindings.interfaces;
  const originalCreateContextualFragment = Range.prototype.createContextualFragment;
  Object.defineProperty(Range.prototype, "createContextualFragment", {
    ...Object.getOwnPropertyDescriptor(Range.prototype, "createContextualFragment"),
    value: function createContextualFragment(string) {
      if (checked || arguments.length < 1) {
        return alreadyChecked(() => Reflect.apply(originalCreateContextualFragment, this, arguments));
      }
      const document = bindings.rangeDocument(this);
      const input = legacyCompliantInput(
        document, string, "Range createContextualFragment", String, { runScripts: true });
      if (input.options === undefined) {
        return alreadyChecked(() => Reflect.apply(originalCreateContextualFragment, this, [input.html]));
      }
      return alreadyChecked(() => bindings.contextualFragment(this, input.html, input.options));
    },
  });

  // insertAdjacentHTML() with parser options parses as the insertion method for its
  // position does; a position it would reject, or a missing parent, it handles itself.
  const adjacentMethods = {
    afterbegin: "prependHTMLUnsafe", afterend: "afterHTMLUnsafe",
    beforebegin: "beforeHTMLUnsafe", beforeend: "appendHTMLUnsafe",
  };
  const originalInsertAdjacentHTML = Element.prototype.insertAdjacentHTML;
  Object.defineProperty(Element.prototype, "insertAdjacentHTML", {
    ...Object.getOwnPropertyDescriptor(Element.prototype, "insertAdjacentHTML"),
    value: function insertAdjacentHTML(position, string) {
      if (checked || arguments.length < 2) {
        return alreadyChecked(() => Reflect.apply(originalInsertAdjacentHTML, this, arguments));
      }
      const where = String(position);
      const input = legacyCompliantInput(this.ownerDocument, string, "Element insertAdjacentHTML", String);
      const method = adjacentMethods[where.replace(/[A-Z]/g, (letter) => letter.toLowerCase())];
      const parent = this.parentNode;
      const isSibling = method === "beforeHTMLUnsafe" || method === "afterHTMLUnsafe";
      if (input.options === undefined || method === undefined || (isSibling && (parent === null || parent.nodeType === 9))) {
        return alreadyChecked(() => Reflect.apply(originalInsertAdjacentHTML, this, [where, input.html]));
      }
      return alreadyChecked(() => Reflect.apply(parsingMethods[method], this, [input.html, input.options]));
    },
  });
  wrapParsingMethod(Element.prototype, "setHTMLUnsafe", "Element setHTMLUnsafe");
  wrapParsingMethod(bindings.interfaces.Document, "parseHTMLUnsafe", "Document parseHTMLUnsafe", false);
  wrapParsingMethod(Element.prototype, "appendHTMLUnsafe", "Element appendHTMLUnsafe");
  wrapParsingMethod(Element.prototype, "prependHTMLUnsafe", "Element prependHTMLUnsafe");
  for (const name of ["beforeHTMLUnsafe", "afterHTMLUnsafe", "replaceWithHTMLUnsafe"]) {
    wrapParsingMethod(Element.prototype, name, `Node ${name}`);
    wrapParsingMethod(bindings.interfaces.CharacterData.prototype, name, `Node ${name}`);
  }
  wrapSetter(HTMLIFrameElement.prototype, "srcdoc", "TrustedHTML", "HTMLIFrameElement srcdoc");
  wrapSetter(HTMLScriptElement.prototype, "src", "TrustedScriptURL", "HTMLScriptElement src", {
    stringify: bindings.usvString,
  });

  // A script's own text setters also set its script text, the only text it runs unchecked.
  // Node's and HTMLElement's setters are no sinks, so text they set is checked when the
  // element is prepared.
  // https://w3c.github.io/trusted-types/dist/spec/#htmlscriptelement-script-text
  const noteVerified = (script, text) => native.setScriptText(bindings.handle(script), text);
  wrapSetter(HTMLScriptElement.prototype, "text", "TrustedScript", "HTMLScriptElement text", { noteVerified });
  for (const name of ["innerText", "textContent"]) {
    wrapSetter(HTMLScriptElement.prototype, name, "TrustedScript", `HTMLScriptElement ${name}`, {
      stringify: nullIsEmpty, noteVerified,
    });
  }

  // "Prepare the script text" for a script whose text no sink gave: the text it may run, or
  // null when the page's policy blocks it or the default policy throws.
  // https://w3c.github.io/trusted-types/dist/spec/#prepare-the-script-text
  bindings.compliantScriptText = function (text) {
    try {
      return compliantString("TrustedScript", text, "HTMLScriptElement text");
    } catch {
      return null;
    }
  };

  // The attribute's trusted type and the sink it is, or null when it is no sink.
  // https://w3c.github.io/trusted-types/dist/spec/#abstract-opdef-get-trusted-type-data-for-attribute
  function attributeSink(element, localName, namespace) {
    const elementNamespace = element.namespaceURI;
    const type = attributeType(element.localName, elementNamespace, localName, namespace);
    if (type === null) return null;
    if (type === "TrustedScript") return { type, sink: `Element ${localName}` };
    if (type === "TrustedHTML") return { type, sink: "HTMLIFrameElement srcdoc" };
    const sink = elementNamespace === svgNamespace ? "SVGScriptElement href" : "HTMLScriptElement src";
    return { type, sink };
  }

  // Get Trusted Types-compliant attribute value.
  // https://w3c.github.io/trusted-types/dist/spec/#get-trusted-types-compliant-attribute-value
  function compliantAttributeValue(element, localName, namespace, value) {
    const data = attributeSink(element, localName, namespace === "" ? null : namespace);
    if (data === null) return String(value);
    return compliantString(data.type, value, data.sink);
  }

  // setAttribute() lowercases the name of an HTML element's attribute in an HTML document.
  const isHTMLDocument = (document) => document !== null && document.contentType === "text/html";
  function setAttributeName(element, name) {
    const qualifiedName = String(name);
    const lowercases = element.namespaceURI === htmlNamespace && isHTMLDocument(element.ownerDocument);
    return lowercases ? qualifiedName.replace(/[A-Z]/g, (letter) => letter.toLowerCase()) : qualifiedName;
  }

  const originalSetAttribute = Element.prototype.setAttribute;
  Object.defineProperty(Element.prototype, "setAttribute", {
    ...Object.getOwnPropertyDescriptor(Element.prototype, "setAttribute"),
    value: function setAttribute(qualifiedName, value) {
      if (checked || arguments.length < 2) return Reflect.apply(originalSetAttribute, this, arguments);
      const verified = compliantAttributeValue(this, setAttributeName(this, qualifiedName), null, value);
      return alreadyChecked(() => Reflect.apply(originalSetAttribute, this, [qualifiedName, verified]));
    },
  });

  const originalSetAttributeNS = Element.prototype.setAttributeNS;
  Object.defineProperty(Element.prototype, "setAttributeNS", {
    ...Object.getOwnPropertyDescriptor(Element.prototype, "setAttributeNS"),
    value: function setAttributeNS(namespace, qualifiedName, value) {
      if (checked || arguments.length < 3) return Reflect.apply(originalSetAttributeNS, this, arguments);
      const localName = String(qualifiedName).split(":").pop();
      const attributeNamespace = namespace === undefined ? null : namespace;
      const verified = compliantAttributeValue(this, localName, attributeNamespace, value);
      return alreadyChecked(() =>
        Reflect.apply(originalSetAttributeNS, this, [namespace, qualifiedName, verified]));
    },
  });

  // setAttributeNode() and setAttributeNodeNS(), and NamedNodeMap's setNamedItem() and
  // setNamedItemNS() through them: "set an attribute" checks the attribute's value first.
  // https://dom.spec.whatwg.org/#concept-element-attributes-set
  for (const name of ["setAttributeNode", "setAttributeNodeNS"]) {
    const original = Element.prototype[name];
    Object.defineProperty(Element.prototype, name, {
      ...Object.getOwnPropertyDescriptor(Element.prototype, name),
      value: {
        [name](attribute) {
          if (checked || !(attribute instanceof Attr)) return Reflect.apply(original, this, arguments);
          const verified = compliantAttributeValue(this, attribute.localName, attribute.namespaceURI, attribute.value);
          const owner = attribute.ownerElement;
          if (owner === null) alreadyChecked(() => { attribute.value = verified; });
          return alreadyChecked(() => Reflect.apply(original, this, [attribute]));
        },
      }[name],
    });
  }

  // Attr's value, and its nodeValue and textContent through it: "set an existing attribute
  // value" checks the value of an attribute that has an element. The members take a string,
  // so a trusted type given to one is a string like any other.
  // https://dom.spec.whatwg.org/#set-an-existing-attribute-value
  const valueDescriptor = Object.getOwnPropertyDescriptor(Attr.prototype, "value");
  Object.defineProperty(Attr.prototype, "value", {
    ...valueDescriptor,
    set: function value(newValue) {
      const element = this.ownerElement;
      if (checked || element === null) return Reflect.apply(valueDescriptor.set, this, [newValue]);
      const verified = compliantAttributeValue(element, this.localName, this.namespaceURI, String(newValue));
      return alreadyChecked(() => Reflect.apply(valueDescriptor.set, this, [verified]));
    },
  });

  // setTimeout() and setInterval() given a string, which they would run as a script.
  // https://html.spec.whatwg.org/multipage/timers-and-user-prompts.html#timer-initialisation-steps
  for (const name of ["setTimeout", "setInterval"]) {
    const original = globalThis[name];
    if (typeof original !== "function") continue;
    Object.defineProperty(globalThis, name, {
      ...Object.getOwnPropertyDescriptor(globalThis, name),
      value: {
        [name](handler, ...rest) {
          if (typeof handler === "function") return Reflect.apply(original, this, [handler, ...rest]);
          const verified = compliantString("TrustedScript", handler, `Window ${name}`);
          return Reflect.apply(original, this, [verified, ...rest]);
        },
      }[name],
    });
  }
})
