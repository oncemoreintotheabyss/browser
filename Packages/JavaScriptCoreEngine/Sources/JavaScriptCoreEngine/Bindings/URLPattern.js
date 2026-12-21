// URLPattern, each one the page's compiled pattern, which also matches. Defined only when the
// page gives URL patterns.
// https://urlpattern.spec.whatwg.org/#urlpattern-class
(function (native, bindings) {
  "use strict";

  if (!native.hasURLPatterns()) return;

  const patterns = new WeakMap();

  function pattern(object) {
    const found = patterns.get(object);
    if (found === undefined) throw new TypeError("Illegal invocation");
    return found;
  }

  // The members of URLPatternInit, in the order the native side takes them.
  const members = [
    "protocol", "username", "password", "hostname", "port", "pathname", "search", "hash",
    "baseURL",
  ];

  // The getters' and the result's components, in the IDL's order.
  const components = [
    "protocol", "username", "password", "hostname", "port", "pathname", "search", "hash",
  ];

  const isObject = (value) =>
    (typeof value === "object" && value !== null) || typeof value === "function";

  // A URLPatternInput: a dictionary for an object, null, or undefined, else a USVString.
  // The dictionary's members are read in lexicographic order, as WebIDL reads them.
  // https://webidl.spec.whatwg.org/#es-union
  function input(value) {
    if (value !== undefined && value !== null && !isObject(value)) {
      return { given: bindings.usvString(value), native: bindings.usvString(value) };
    }
    const dictionary = {};
    if (value !== undefined && value !== null) {
      for (const name of [...members].sort()) {
        const member = value[name];
        if (member !== undefined) dictionary[name] = bindings.usvString(member);
      }
    }
    return { given: dictionary, native: members.map((name) => dictionary[name] ?? null) };
  }

  // https://urlpattern.spec.whatwg.org/#dictdef-urlpatternoptions
  function options(value) {
    if (value !== undefined && value !== null && !isObject(value)) {
      throw new TypeError("URLPatternOptions must be an object");
    }
    return Boolean(value?.ignoreCase);
  }

  // The constructor's overloads: a string second argument is the base URL.
  // https://webidl.spec.whatwg.org/#es-overloads
  function constructorArguments(args) {
    const [first, second, third] = args;
    if (args.length >= 2 && second !== undefined && second !== null && !isObject(second)) {
      return { input: input(first), baseURL: bindings.usvString(second), ignoreCase: options(third) };
    }
    return { input: input(first), baseURL: undefined, ignoreCase: options(second) };
  }

  // The match the native side answers, as a URLPatternResult; null for none.
  // https://urlpattern.spec.whatwg.org/#dictdef-urlpatternresult
  function result(flat, given, baseURL) {
    if (flat.length === 0) return null;
    if (flat[0] === "error") throw new TypeError(flat[1]);
    const matched = { inputs: baseURL === undefined ? [given] : [given, baseURL] };
    let index = 1;
    while (index < flat.length) {
      const name = flat[index];
      const componentInput = flat[index + 1];
      const count = Number(flat[index + 2]);
      index += 3;
      const groups = {};
      for (let group = 0; group < count; group++) {
        groups[flat[index]] = flat[index + 1] === "1" ? flat[index + 2] : undefined;
        index += 3;
      }
      matched[name] = { input: componentInput, groups };
    }
    const ordered = { inputs: matched.inputs };
    for (const name of components) ordered[name] = matched[name];
    return ordered;
  }

  function match(object, value, baseURL) {
    const compiled = pattern(object);
    const converted = input(value);
    const base = baseURL === undefined ? undefined : bindings.usvString(baseURL);
    return result(native.matchURLPattern(compiled, converted.native, base), converted.given, base);
  }

  class URLPattern {
    constructor(...args) {
      const { input: converted, baseURL, ignoreCase } = constructorArguments(args);
      const compiled = native.compileURLPattern(converted.native, baseURL, ignoreCase);
      if (typeof compiled === "string") throw new TypeError(compiled);
      patterns.set(this, compiled);
    }

    test(value = undefined, baseURL = undefined) {
      return match(this, value, baseURL) !== null;
    }

    exec(value = undefined, baseURL = undefined) {
      return match(this, value, baseURL);
    }

    get hasRegExpGroups() {
      return native.urlPatternHasRegExpGroups(pattern(this));
    }

    // Proposed, not in the standard: which of two patterns' component is more specific.
    // https://github.com/whatwg/urlpattern/issues/61
    static compareComponent(component, left, right) {
      const name = componentName(component);
      const compiled = [left, right].map((value) =>
        pattern(patterns.has(value) ? value : new URLPattern(value)));
      return native.compareURLPatternComponent(name, compiled[0], compiled[1]);
    }

    // Proposed, not in the standard: the component's pattern with its named groups filled in.
    // https://github.com/whatwg/urlpattern/issues/73
    generate(component, groups) {
      const compiled = pattern(this);
      const name = componentName(component);
      const record = stringRecord(groups);
      const answer = native.generateURLPattern(compiled, name, record.names, record.values);
      if (answer[0] === "error") throw new TypeError(answer[1]);
      return answer[1];
    }
  }

  // A URLPatternComponent enumeration value.
  // https://webidl.spec.whatwg.org/#es-enumeration
  function componentName(value) {
    const name = `${value}`;
    if (!components.includes(name)) throw new TypeError(`"${name}" is not a URL pattern component`);
    return name;
  }

  // A record<USVString, USVString>: an object's own enumerable string keys and their values.
  // https://webidl.spec.whatwg.org/#es-record
  function stringRecord(value) {
    if (value === undefined || value === null) return { names: [], values: [] };
    if (!isObject(value)) throw new TypeError("groups must be an object");
    const names = [];
    const values = [];
    for (const key of Reflect.ownKeys(value)) {
      if (typeof key !== "string") continue;
      const descriptor = Reflect.getOwnPropertyDescriptor(value, key);
      if (descriptor === undefined || !descriptor.enumerable) continue;
      names.push(bindings.usvString(key));
      values.push(bindings.usvString(value[key]));
    }
    return { names, values };
  }

  for (const name of components) {
    Object.defineProperty(URLPattern.prototype, name, {
      get() { return native.urlPatternString(pattern(this), name); },
      enumerable: true,
      configurable: true,
    });
  }
  Object.defineProperty(URLPattern.prototype, Symbol.toStringTag, { value: "URLPattern", configurable: true });

  bindings.expose("URLPattern", URLPattern);
})
