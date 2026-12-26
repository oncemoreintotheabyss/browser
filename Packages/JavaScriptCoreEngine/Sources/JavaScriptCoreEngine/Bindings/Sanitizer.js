// Sanitizer: a configuration the page keeps (its HTMLSanitizing), which scripts make from a
// SanitizerConfig dictionary or the "default" preset, change with its methods, and read with
// get(). The bindings only convert arguments and results per Web IDL. Defined only when the
// page gives sanitizers.
// https://html.spec.whatwg.org/#the-sanitizer-interface
(function (native, bindings) {
  "use strict";

  if (!native.hasSanitizing()) return;

  const htmlNamespace = "http://www.w3.org/1999/xhtml";
  const sanitizers = new WeakMap();

  function sanitizer(object) {
    const handle = sanitizers.get(object);
    if (handle === undefined) throw new TypeError("Illegal invocation");
    return handle;
  }

  const isObject = (value) =>
    (typeof value === "object" && value !== null) || typeof value === "function";

  // A DOMString: a Symbol throws.
  // https://webidl.spec.whatwg.org/#es-DOMString
  const domString = (value) => `${value}`;

  // A sequence<T>, each item converted by `convert`.
  // https://webidl.spec.whatwg.org/#js-sequence
  function sequence(value, convert, what) {
    if (!isObject(value)) throw new TypeError(`${what} is not a sequence`);
    const method = value[Symbol.iterator];
    if (typeof method !== "function") throw new TypeError(`${what} is not iterable`);
    const items = [];
    for (const item of { [Symbol.iterator]: () => method.call(value) }) items.push(convert(item));
    return items;
  }

  // A dictionary's member: undefined for a dictionary given as null or undefined.
  // https://webidl.spec.whatwg.org/#js-dictionary
  function member(dictionary, name) {
    if (dictionary === undefined || dictionary === null) return undefined;
    if (!isObject(dictionary)) throw new TypeError("Not a dictionary");
    return dictionary[name];
  }

  // Whether a (DOMString or dictionary) union takes the dictionary.
  // https://webidl.spec.whatwg.org/#es-union
  const takesDictionary = (value) => value === undefined || value === null || isObject(value);

  // A SanitizerElement or SanitizerAttribute: a string as itself, a dictionary as
  // [name, namespace], its namespace `defaultNamespace` when it is not there.
  function name(value, defaultNamespace, what) {
    if (!takesDictionary(value)) return domString(value);
    const given = member(value, "name");
    if (given === undefined) throw new TypeError(`${what} needs a name`);
    const nameString = domString(given);
    const namespace = member(value, "namespace");
    if (namespace === undefined) return [nameString, defaultNamespace];
    return [nameString, namespace === null ? null : domString(namespace)];
  }

  const attributeName = (value) => name(value, null, "SanitizerAttribute");
  const elementName = (value) => name(value, htmlNamespace, "SanitizerElement");
  const attributeNames = (value, what) => sequence(value, attributeName, what);
  const elementNames = (value, what) => sequence(value, elementName, what);

  // A SanitizerElementWithAttributes: [name, attributes, removeAttributes], each list null
  // when it is not there.
  function elementWithAttributes(value) {
    const element = elementName(value);
    if (typeof element === "string") return [element, null, null];
    const allowed = member(value, "attributes");
    const removed = member(value, "removeAttributes");
    return [
      element,
      allowed === undefined ? null : attributeNames(allowed, "attributes"),
      removed === undefined ? null : attributeNames(removed, "removeAttributes"),
    ];
  }

  // A SanitizerPI, as its target.
  function processingInstruction(value) {
    if (!takesDictionary(value)) return domString(value);
    const target = member(value, "target");
    if (target === undefined) throw new TypeError("SanitizerProcessingInstruction needs a target");
    return domString(target);
  }

  const processingInstructions = (value, what) => sequence(value, processingInstruction, what);
  const elementsWithAttributes = (value, what) => sequence(value, elementWithAttributes, what);
  const boolean = (value) => Boolean(value);

  // A SanitizerConfig: its members read in lexicographic order, as Web IDL reads them, and
  // handed over in the order the native side takes them, each null when it is not there.
  function config(value) {
    const read = (key, convert) => {
      const given = member(value, key);
      return given === undefined ? null : convert(given, key);
    };
    const attributes = read("attributes", attributeNames);
    const comments = read("comments", boolean);
    const dataAttributes = read("dataAttributes", boolean);
    const elements = read("elements", elementsWithAttributes);
    const javascriptURLs = read("javascriptURLs", boolean);
    const allowedInstructions = read("processingInstructions", processingInstructions);
    const removeAttributes = read("removeAttributes", attributeNames);
    const removeElements = read("removeElements", elementNames);
    const removedInstructions = read("removeProcessingInstructions", processingInstructions);
    const replaceWithChildrenElements = read("replaceWithChildrenElements", elementNames);
    return [
      elements, removeElements, replaceWithChildrenElements, allowedInstructions,
      removedInstructions, attributes, removeAttributes, comments, dataAttributes, javascriptURLs,
    ];
  }

  // The configuration get() returns, a dictionary with its members in Web IDL's order: an
  // inherited dictionary's first, then each dictionary's in lexicographic order.
  const nameObject = (item) => ({ name: item.name, namespace: item.namespace });
  function elementObject(item) {
    const result = nameObject(item);
    if (item.attributes !== undefined) result.attributes = item.attributes.map(nameObject);
    if (item.removeAttributes !== undefined) {
      result.removeAttributes = item.removeAttributes.map(nameObject);
    }
    return result;
  }
  const targetObject = (target) => ({ target });
  function configObject(given) {
    const result = {};
    const copy = (key, convert) => {
      if (given[key] !== undefined) result[key] = convert(given[key]);
    };
    copy("attributes", (list) => list.map(nameObject));
    copy("comments", boolean);
    copy("dataAttributes", boolean);
    copy("elements", (list) => list.map(elementObject));
    copy("javascriptURLs", boolean);
    copy("processingInstructions", (list) => list.map(targetObject));
    copy("removeAttributes", (list) => list.map(nameObject));
    copy("removeElements", (list) => list.map(nameObject));
    copy("removeProcessingInstructions", (list) => list.map(targetObject));
    copy("replaceWithChildrenElements", (list) => list.map(nameObject));
    return result;
  }

  // Runs the method `method` of the sanitizer `object` with its one argument converted.
  function change(object, method, args, convert) {
    const handle = sanitizer(object);
    if (args.length < 1) throw new TypeError(`${method} needs 1 argument`);
    return native.sanitizerChange(handle, method, convert(args[0]));
  }

  class Sanitizer {
    // https://html.spec.whatwg.org/#dom-sanitizer-constructor
    constructor(configuration = "default") {
      const isPreset = !takesDictionary(configuration);
      if (isPreset && domString(configuration) !== "default") {
        throw new TypeError(`"${domString(configuration)}" is not a SanitizerPresets value`);
      }
      const handle = native.makeSanitizer(isPreset ? null : config(configuration));
      if (handle === null || handle === undefined) {
        throw new TypeError("The Sanitizer configuration is not valid");
      }
      sanitizers.set(this, handle);
    }

    // https://html.spec.whatwg.org/#dom-sanitizer-get
    get() {
      return configObject(native.sanitizerConfiguration(sanitizer(this)));
    }

    allowElement(element) {
      return change(this, "allowElement", arguments, elementWithAttributes);
    }

    removeElement(element) {
      return change(this, "removeElement", arguments, elementName);
    }

    replaceElementWithChildren(element) {
      return change(this, "replaceElementWithChildren", arguments, elementName);
    }

    allowProcessingInstruction(pi) {
      return change(this, "allowProcessingInstruction", arguments, processingInstruction);
    }

    removeProcessingInstruction(pi) {
      return change(this, "removeProcessingInstruction", arguments, processingInstruction);
    }

    allowAttribute(attribute) {
      return change(this, "allowAttribute", arguments, attributeName);
    }

    removeAttribute(attribute) {
      return change(this, "removeAttribute", arguments, attributeName);
    }

    setComments(allow) {
      return change(this, "setComments", arguments, boolean);
    }

    setDataAttributes(allow) {
      return change(this, "setDataAttributes", arguments, boolean);
    }

    setJavascriptURLs(allow) {
      return change(this, "setJavascriptURLs", arguments, boolean);
    }

    // https://html.spec.whatwg.org/#dom-sanitizer-removeunsafe
    removeUnsafe() {
      return native.sanitizerChange(sanitizer(this), "removeUnsafe", null);
    }
  }

  bindings.expose("Sanitizer", Sanitizer);

  // "Get a sanitizer config from options": the parser sanitizer configuration the options'
  // `sanitizer` member gives (a Sanitizer, a SanitizerConfig, or the "default" preset, which
  // is also what a safe method uses when there is none), or null for an unsafe method given
  // none. A configuration that is not valid throws a TypeError.
  // https://html.spec.whatwg.org/#get-a-sanitizer-config-from-options
  bindings.parserSanitizer = function parserSanitizer(options, safe) {
    let given = member(options, "sanitizer");
    if (given === undefined) {
      if (!safe) return null;
      given = "default";
    }
    let configuration = null;
    if (sanitizers.has(given)) {
      configuration = sanitizers.get(given);
    } else if (takesDictionary(given)) {
      configuration = config(given);
    } else if (domString(given) !== "default") {
      throw new TypeError(`"${domString(given)}" is not a SanitizerPresets value`);
    }
    const handle = native.parserSanitizer(configuration, safe);
    if (handle === null || handle === undefined) {
      throw new TypeError("The Sanitizer configuration is not valid");
    }
    return handle;
  };
})
