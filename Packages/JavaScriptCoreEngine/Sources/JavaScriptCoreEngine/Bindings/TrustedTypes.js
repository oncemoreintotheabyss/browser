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
    for (const name of ["createHTML", "createScript", "createScriptURL"]) {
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

  class TrustedTypePolicy {
    constructor() { bindings.illegalConstructor(); }
    get name() { return policyOf(this).name; }
    createHTML(input, ...args) { return createTrusted(this, "TrustedHTML", String(input), args); }
    createScript(input, ...args) { return createTrusted(this, "TrustedScript", String(input), args); }
    createScriptURL(input, ...args) {
      return createTrusted(this, "TrustedScriptURL", String(input), args);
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
    createPolicy(policyName, policyOptions) {
      if (arguments.length < 1) throw new TypeError("createPolicy needs 1 argument");
      const factory = factoryOf(this);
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
    isHTML(value) { return isTrusted(value, "TrustedHTML"); }
    isScript(value) { return isTrusted(value, "TrustedScript"); }
    isScriptURL(value) { return isTrusted(value, "TrustedScriptURL"); }
    get emptyHTML() { return factoryOf(this).emptyHTML; }
    get emptyScript() { return factoryOf(this).emptyScript; }
    get defaultPolicy() { return factoryOf(this).defaultPolicy; }

    getAttributeType(tagName, attribute, elementNs = "", attrNs = "") {
      if (arguments.length < 2) throw new TypeError("getAttributeType needs 2 arguments");
      return attributeType(
        asciiLowercase(String(tagName)), namespaceOr(elementNs, htmlNamespace),
        asciiLowercase(String(attribute)), namespaceOr(attrNs, null));
    }
    getPropertyType(tagName, property, elementNs = "") {
      if (arguments.length < 2) throw new TypeError("getPropertyType needs 2 arguments");
      return propertyType(
        asciiLowercase(String(tagName)), namespaceOr(elementNs, htmlNamespace), String(property));
    }
  }

  for (const [name, constructor] of Object.entries({ ...classes, TrustedTypePolicy, TrustedTypePolicyFactory })) {
    Object.defineProperty(constructor.prototype, Symbol.toStringTag, { value: name, configurable: true });
    bindings.expose(name, constructor);
  }

  const factory = Object.create(TrustedTypePolicyFactory.prototype);
  factories.set(factory, {
    createdPolicyNames: [], defaultPolicy: null,
    emptyHTML: makeTrusted("TrustedHTML", ""), emptyScript: makeTrusted("TrustedScript", "")
  });
  // https://w3c.github.io/trusted-types/dist/spec/#dom-windoworworkerglobalscope-trustedtypes
  Object.defineProperty(globalThis, "trustedTypes", {
    get() { return factory; }, enumerable: true, configurable: true
  });

  // What the injection sinks need: whether a value is a trusted type, its data, an
  // attribute's trusted type, and the default policy's value for a string.
  bindings.trustedTypes = {
    isTrusted,
    dataOf,
    attributeType,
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
