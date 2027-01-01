// Trusted Types: the window's `trustedTypes` factory, its policies, and TrustedHTML,
// TrustedScript, and TrustedScriptURL. The page's Content Security Policy decides which
// policies may be created (`native.trustedTypesPolicyCreation`); the injection sinks are
// TrustedTypesSinks.js's.
// https://w3c.github.io/trusted-types/dist/spec/
(function (native, bindings) {
  "use strict";

  const htmlNamespace = "http://www.w3.org/1999/xhtml";
  const svgNamespace = "http://www.w3.org/2000/svg";
  const mathMLNamespace = "http://www.w3.org/1998/Math/MathML";
  const xlinkNamespace = "http://www.w3.org/1999/xlink";

  // Each trusted value's data, by its object; the map's keys are the brand.
  const values = new WeakMap();
  const dataOf = (object) => {
    if (!values.has(object)) throw new TypeError("Illegal invocation");
    return values.get(object).data;
  };
  const isTrusted = (value, type) => values.has(value) && values.get(value).type === type;

  function makeTrusted(type, data) {
    const object = Object.create(classes[type].prototype);
    values.set(object, { type, data });
    return object;
  }

  // Whether `strings` looks like a template strings array: frozen, with a frozen `raw`.
  // A script cannot tell one made by hand that way from a literal's, and neither can this.
  // https://tc39.es/proposal-array-is-template-object/
  function isTemplateStrings(strings) {
    return Array.isArray(strings) && Object.isFrozen(strings) && Array.isArray(strings.raw) &&
      Object.isFrozen(strings.raw);
  }

  // https://w3c.github.io/trusted-types/dist/spec/#create-a-trusted-type-from-literal-algorithm
  function fromLiteral(type, strings) {
    if (!isTemplateStrings(strings) || strings.length !== 1) {
      throw new TypeError("fromLiteral takes a template literal with no substitutions");
    }
    return makeTrusted(type, strings[0]);
  }

  class TrustedHTML {
    constructor() { bindings.illegalConstructor(); }
    toString() { return dataOf(this); }
    toJSON() { return dataOf(this); }
    static fromLiteral(templateStringsArray) { return fromLiteral("TrustedHTML", templateStringsArray); }
  }

  class TrustedScript {
    constructor() { bindings.illegalConstructor(); }
    toString() { return dataOf(this); }
    toJSON() { return dataOf(this); }
    static fromLiteral(templateStringsArray) { return fromLiteral("TrustedScript", templateStringsArray); }
  }

  class TrustedScriptURL {
    constructor() { bindings.illegalConstructor(); }
    toString() { return dataOf(this); }
    toJSON() { return dataOf(this); }
    static fromLiteral(templateStringsArray) {
      return fromLiteral("TrustedScriptURL", templateStringsArray);
    }
  }

  const classes = { TrustedHTML, TrustedScript, TrustedScriptURL };
  const callbackNames = {
    TrustedHTML: "createHTML", TrustedScript: "createScript", TrustedScriptURL: "createScriptURL"
  };

  const isObject = (value) =>
    (typeof value === "object" && value !== null) || typeof value === "function";

  // Each TrustedHTMLParserOptions' runScripts and sanitizer, a Sanitizer or null, fixed when
  // it is made.
  // https://w3c.github.io/trusted-types/dist/spec/#trusted-html-parser-options
  const parserOptions = new WeakMap();

  class TrustedHTMLParserOptions {
    constructor() { bindings.illegalConstructor(); }
  }

  // A SetHTMLUnsafeOptions dictionary, its members read in order; a value that is not an
  // object (other than null and undefined, the empty dictionary) throws.
  // https://webidl.spec.whatwg.org/#js-dictionary
  function setHTMLUnsafeOptions(value) {
    if (value === undefined || value === null) return {};
    if (!isObject(value)) throw new TypeError("The parser options are not a dictionary");
    const options = {};
    const runScripts = value.runScripts;
    if (runScripts !== undefined) options.runScripts = Boolean(runScripts);
    const sanitizer = value.sanitizer;
    if (sanitizer !== undefined) options.sanitizer = sanitizer;
    return options;
  }

  // Get a sanitizer from dictionary: a new Sanitizer configured as the options' `sanitizer`
  // member, a copy when it is a Sanitizer, or null when there is none.
  // https://w3c.github.io/trusted-types/dist/spec/#get-a-sanitizer-from-dictionary
  function sanitizerFrom(options) {
    const given = options.sanitizer;
    if (given === undefined || given === null) return null;
    const { Sanitizer } = bindings.interfaces;
    if (Sanitizer === undefined) throw new TypeError("Sanitizers are not supported");
    return new Sanitizer(given instanceof Sanitizer ? given.get() : given);
  }

  // Create a parser options callback argument: the options' runScripts and a copy of their
  // sanitizer, so the callback cannot change what it was given.
  // https://w3c.github.io/trusted-types/dist/spec/#create-a-parser-options-callback-argument
  function parserOptionsArgument(options) {
    const argument = { runScripts: options.runScripts ?? false };
    const sanitizer = sanitizerFrom(options);
    if (sanitizer !== null) argument.sanitizer = sanitizer;
    return argument;
  }

  // A new TrustedHTMLParserOptions from the SetHTMLUnsafeOptions a callback gave.
  function makeParserOptions(value) {
    const options = setHTMLUnsafeOptions(value);
    const object = Object.create(TrustedHTMLParserOptions.prototype);
    parserOptions.set(object, {
      runScripts: options.runScripts ?? false, sanitizer: sanitizerFrom(options)
    });
    return object;
  }

  // Each policy's name and options.
  const policies = new WeakMap();
  const policyOf = (object) => {
    if (!policies.has(object)) throw new TypeError("Illegal invocation");
    return policies.get(object);
  };

  // A TrustedTypePolicyOptions dictionary: each member a callback function or missing.
  function convertOptions(options) {
    if (options !== undefined && options !== null && typeof options !== "object" &&
        typeof options !== "function") {
      throw new TypeError("The policy options are not an object");
    }
    const converted = {};
    for (const name of ["createHTML", "createParserOptions", "createScript", "createScriptURL"]) {
      const callback = options?.[name];
      if (callback === undefined) continue;
      if (typeof callback !== "function") throw new TypeError(`${name} is not a function`);
      converted[name] = callback;
    }
    return converted;
  }

  // https://w3c.github.io/trusted-types/dist/spec/#create-a-trusted-type-algorithm
  function createTrusted(policy, type, input, args) {
    const callback = policyOf(policy).options[callbackNames[type]];
    if (callback === undefined) {
      throw new TypeError(`The policy has no ${callbackNames[type]}`);
    }
    const value = callback.call(undefined, input, ...args);
    return makeTrusted(type, value === null || value === undefined ? "" : String(value));
  }

  function requireArguments(given, count, name) {
    if (given.length < count) {
      throw new TypeError(`${name} needs ${count} argument${count === 1 ? "" : "s"}`);
    }
  }

  class TrustedTypePolicy {
    constructor() { bindings.illegalConstructor(); }
    get name() { return policyOf(this).name; }
    createHTML(input, ...args) {
      requireArguments(arguments, 1, "createHTML");
      return createTrusted(this, "TrustedHTML", String(input), args);
    }
    createScript(input, ...args) {
      requireArguments(arguments, 1, "createScript");
      return createTrusted(this, "TrustedScript", String(input), args);
    }
    createScriptURL(input, ...args) {
      requireArguments(arguments, 1, "createScriptURL");
      return createTrusted(this, "TrustedScriptURL", String(input), args);
    }

    // Create a trusted type for "TrustedHTMLParserOptions": the callback's options, which it
    // must give.
    // https://w3c.github.io/trusted-types/dist/spec/#dom-trustedtypepolicy-createparseroptions
    createParserOptions(options = {}, ...args) {
      const callback = policyOf(this).options.createParserOptions;
      const argument = parserOptionsArgument(setHTMLUnsafeOptions(options));
      if (callback === undefined) throw new TypeError("The policy has no createParserOptions");
      const value = callback.call(undefined, argument, ...args);
      if (value === null || value === undefined) {
        throw new TypeError("createParserOptions gave no options");
      }
      return makeParserOptions(value);
    }
  }

  const asciiLowercase = (string) => string.replace(/[A-Z]/g, (letter) => letter.toLowerCase());
  // A namespace argument: null and the empty string are the default, `fallback`.
  const namespaceOr = (namespace, fallback) =>
    namespace === null || namespace === undefined || String(namespace) === "" ? fallback : String(namespace);

  // The `on…` content attributes of the event handlers the bindings know.
  const eventHandlerAttributes = new Set(bindings.eventHandlerTypes.map((type) => `on${type}`));

  // https://w3c.github.io/trusted-types/dist/spec/#abstract-opdef-get-trusted-type-data-for-attribute
  function attributeType(localName, elementNamespace, attribute, attributeNamespace) {
    const elementIsHTMLSVGOrMathML = [htmlNamespace, svgNamespace, mathMLNamespace].includes(elementNamespace);
    if (attributeNamespace === null) {
      if (elementIsHTMLSVGOrMathML && eventHandlerAttributes.has(attribute)) return "TrustedScript";
      if (elementNamespace === htmlNamespace && localName === "iframe" && attribute === "srcdoc") {
        return "TrustedHTML";
      }
      if (elementNamespace === htmlNamespace && localName === "script" && attribute === "src") {
        return "TrustedScriptURL";
      }
    }
    if (elementNamespace === svgNamespace && localName === "script" && attribute === "href" &&
        (attributeNamespace === null || attributeNamespace === xlinkNamespace)) {
      return "TrustedScriptURL";
    }
    return null;
  }

  // https://w3c.github.io/trusted-types/dist/spec/#dom-trustedtypepolicyfactory-getpropertytype
  function propertyType(localName, elementNamespace, property) {
    if (property === "innerHTML" || property === "outerHTML") return "TrustedHTML";
    if (elementNamespace !== htmlNamespace) return null;
    if (localName === "iframe" && property === "srcdoc") return "TrustedHTML";
    if (localName === "script") {
      if (property === "src") return "TrustedScriptURL";
      if (["innerText", "text", "textContent"].includes(property)) return "TrustedScript";
    }
    return null;
  }

  // Each factory's created policy names and default policy.
  const factories = new WeakMap();
  const factoryOf = (object) => {
    if (!factories.has(object)) throw new TypeError("Illegal invocation");
    return factories.get(object);
  };

  class TrustedTypePolicyFactory {
    constructor() { bindings.illegalConstructor(); }

    // https://w3c.github.io/trusted-types/dist/spec/#create-a-trusted-type-policy
    createPolicy(policyName, policyOptions = {}) {
      const factory = factoryOf(this);
      requireArguments(arguments, 1, "createPolicy");
      const name = String(policyName);
      const check = native.trustedTypesPolicyCreation(name, factory.createdPolicyNames);
      bindings.reportViolations(check.violations);
      if (check.blocked) {
        throw new TypeError(`Content Security Policy does not allow the policy ${name}`);
      }
      if (name === "default" && factory.defaultPolicy !== null) {
        throw new TypeError("The default policy already exists");
      }
      const policy = Object.create(TrustedTypePolicy.prototype);
      policies.set(policy, { name, options: convertOptions(policyOptions) });
      factory.createdPolicyNames.push(name);
      if (name === "default") factory.defaultPolicy = policy;
      return policy;
    }
    isHTML(value) {
      factoryOf(this);
      requireArguments(arguments, 1, "isHTML");
      return isTrusted(value, "TrustedHTML");
    }
    isScript(value) {
      factoryOf(this);
      requireArguments(arguments, 1, "isScript");
      return isTrusted(value, "TrustedScript");
    }
    isScriptURL(value) {
      factoryOf(this);
      requireArguments(arguments, 1, "isScriptURL");
      return isTrusted(value, "TrustedScriptURL");
    }
    get emptyHTML() { return factoryOf(this).emptyHTML; }
    get emptyScript() { return factoryOf(this).emptyScript; }
    get defaultPolicy() { return factoryOf(this).defaultPolicy; }

    getAttributeType(tagName, attribute, elementNs = "", attrNs = "") {
      factoryOf(this);
      requireArguments(arguments, 2, "getAttributeType");
      return attributeType(
        asciiLowercase(String(tagName)), namespaceOr(elementNs, htmlNamespace),
        asciiLowercase(String(attribute)), namespaceOr(attrNs, null));
    }
    getPropertyType(tagName, property, elementNs = "") {
      factoryOf(this);
      requireArguments(arguments, 2, "getPropertyType");
      return propertyType(
        asciiLowercase(String(tagName)), namespaceOr(elementNs, htmlNamespace), String(property));
    }
  }

  const exposed = { ...classes, TrustedHTMLParserOptions, TrustedTypePolicy, TrustedTypePolicyFactory };
  for (const [name, constructor] of Object.entries(exposed)) {
    Object.defineProperty(constructor.prototype, Symbol.toStringTag, { value: name, configurable: true });
    bindings.expose(name, constructor);
  }

  const factory = Object.create(TrustedTypePolicyFactory.prototype);
  factories.set(factory, {
    createdPolicyNames: [], defaultPolicy: null,
    emptyHTML: makeTrusted("TrustedHTML", ""), emptyScript: makeTrusted("TrustedScript", "")
  });
  // https://w3c.github.io/trusted-types/dist/spec/#dom-windoworworkerglobalscope-trustedtypes
  // Defined from a literal's getter, so that it is named "get trustedTypes".
  const attribute = {
    get trustedTypes() {
      if (this !== undefined && this !== null && bindings.windowOf(this) !== globalThis) {
        throw new TypeError("Illegal invocation");
      }
      return factory;
    },
  };
  Object.defineProperty(globalThis, "trustedTypes", Object.getOwnPropertyDescriptor(attribute, "trustedTypes"));

  // What the injection sinks need: whether a value is a trusted type, its data, an
  // attribute's trusted type, and the default policy's value for a string.
  bindings.trustedTypes = {
    isTrusted,
    dataOf,
    attributeType,
    setHTMLUnsafeOptions,
    parserOptionsArgument,
    makeParserOptions,
    // A TrustedHTMLParserOptions' runScripts and sanitizer, or undefined for anything else.
    parserOptionsOf: (object) => parserOptions.get(object),
    // The default policy's createParserOptions, or undefined.
    defaultParserOptionsCallback() {
      const policy = factoryOf(factory).defaultPolicy;
      return policy === null ? undefined : policyOf(policy).options.createParserOptions;
    },
    // Process value with a default policy: the default policy's value for `input`, or null
    // when there is no default policy, it has no callback for `type`, or the callback gives
    // null or undefined. The callback gets `type` and `sink` after the input.
    // https://w3c.github.io/trusted-types/dist/spec/#process-value-with-a-default-policy-algorithm
    defaultPolicyValue(type, input, sink) {
      const policy = factoryOf(factory).defaultPolicy;
      if (policy === null) return null;
      const callback = policyOf(policy).options[callbackNames[type]];
      if (callback === undefined) return null;
      const value = callback.call(undefined, input, type, sink);
      return value === null || value === undefined ? null : String(value);
    },
  };
})
