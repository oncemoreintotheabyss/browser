// DOMTokenList: the ordered set of tokens in one of an element's attributes, as
// `Element.classList` gives the `class` attribute's. Its tokens are read from the attribute
// on each use, so a change to the attribute is seen at once, and each change writes the set
// back to it.
// https://dom.spec.whatwg.org/#interface-domtokenlist
(function (native, bindings) {
  "use strict";

  // Each list's element and the local name of its attribute.
  const lists = new WeakMap();

  function state(list) {
    const found = lists.get(list);
    if (found === undefined) throw new TypeError("Illegal invocation");
    return found;
  }

  // https://dom.spec.whatwg.org/#concept-ordered-set-parser
  function tokens(list) {
    const { element, attribute } = state(list);
    const value = element.getAttribute(attribute) ?? "";
    return [...new Set(value.split(/[\t\n\f\r ]+/).filter((token) => token !== ""))];
  }

  // https://dom.spec.whatwg.org/#concept-dtl-update
  function update(list, set) {
    const { element, attribute } = state(list);
    if (!element.hasAttribute(attribute) && set.length === 0) return;
    element.setAttribute(attribute, set.join(" "));
  }

  function validate(token) {
    if (token === "") throw bindings.makeDOMException("SyntaxError", "The token is empty.");
    if (/[\t\n\f\r ]/.test(token)) {
      throw bindings.makeDOMException("InvalidCharacterError", "The token contains whitespace.");
    }
  }

  function needs(count, given, method) {
    if (given < count) throw new TypeError(`${method} needs ${count} argument`);
  }

  // A property name that is an array index, as a number; undefined for any other name.
  function index(name) {
    if (typeof name !== "string" || !/^(0|[1-9][0-9]*)$/.test(name)) return undefined;
    const number = Number(name);
    return number < 4294967295 ? number : undefined;
  }

  class DOMTokenList {
    constructor() { bindings.illegalConstructor(); }

    get length() { return tokens(this).length; }

    item(position) {
      needs(1, arguments.length, "item");
      return tokens(this)[Number(position) >>> 0] ?? null;
    }

    contains(token) {
      needs(1, arguments.length, "contains");
      return tokens(this).includes(String(token));
    }

    add(...added) {
      added = added.map(String);
      added.forEach(validate);
      const set = tokens(this);
      for (const token of added) if (!set.includes(token)) set.push(token);
      update(this, set);
    }

    remove(...removed) {
      removed = removed.map(String);
      removed.forEach(validate);
      update(this, tokens(this).filter((token) => !removed.includes(token)));
    }

    toggle(token, force = undefined) {
      needs(1, arguments.length, "toggle");
      token = String(token);
      validate(token);
      const set = tokens(this);
      if (set.includes(token)) {
        if (force !== undefined && Boolean(force)) return true;
        update(this, set.filter((each) => each !== token));
        return false;
      }
      if (force !== undefined && !force) return false;
      update(this, [...set, token]);
      return true;
    }

    replace(token, newToken) {
      needs(2, arguments.length, "replace");
      token = String(token);
      newToken = String(newToken);
      if (token === "" || newToken === "") validate("");
      validate(token);
      validate(newToken);
      const set = tokens(this);
      if (!set.includes(token)) return false;
      const replaced = [];
      for (const each of set) {
        const next = each === token ? newToken : each;
        if (!replaced.includes(next)) replaced.push(next);
      }
      update(this, replaced);
      return true;
    }

    // An attribute with no supported tokens, as `class`, throws; with them, the token is
    // compared ASCII case-insensitively.
    // https://dom.spec.whatwg.org/#concept-domtokenlist-validation
    supports(token) {
      needs(1, arguments.length, "supports");
      const { supported } = state(this);
      if (supported === undefined) throw new TypeError("The attribute has no supported tokens");
      return supported.includes(String(token).toLowerCase());
    }

    get value() {
      const { element, attribute } = state(this);
      return element.getAttribute(attribute) ?? "";
    }

    set value(value) {
      const { element, attribute } = state(this);
      element.setAttribute(attribute, String(value));
    }

    toString() { return this.value; }
  }
  bindings.enumerateMembers(DOMTokenList);
  for (const method of ["entries", "keys", "values", "forEach"]) {
    Object.defineProperty(DOMTokenList.prototype, method, {
      value: Array.prototype[method], writable: true, enumerable: true, configurable: true,
    });
  }
  Object.defineProperty(DOMTokenList.prototype, Symbol.iterator, {
    value: Array.prototype.values, writable: true, configurable: true,
  });
  Object.defineProperty(DOMTokenList.prototype, Symbol.toStringTag, {
    value: "DOMTokenList", configurable: true,
  });

  // One list per element and attribute, as `classList` returns the same object each time.
  const made = new WeakMap();

  // Defines a reflected [SameObject, PutForwards=value] DOMTokenList attribute `name` on
  // `prototype`, over the content attribute `attribute`, with the lowercase `supported` tokens
  // its `supports()` knows, or none.
  // https://html.spec.whatwg.org/multipage/common-dom-interfaces.html#reflecting-content-attributes-in-idl-attributes
  bindings.defineTokenList = function (prototype, name, attribute, supported = undefined) {
    const get = function () {
      bindings.handle(this);
      return bindings.tokenList(this, attribute, supported);
    };
    Object.defineProperty(get, "name", { value: `get ${name}`, configurable: true });
    Object.defineProperty(prototype, name, {
      get, set: bindings.putForwards(name, "value"), enumerable: true, configurable: true
    });
  };

  bindings.tokenList = function (element, attribute, supported = undefined) {
    let byAttribute = made.get(element);
    if (byAttribute === undefined) {
      byAttribute = new Map();
      made.set(element, byAttribute);
    }
    const existing = byAttribute.get(attribute);
    if (existing !== undefined) return existing;
    const list = new Proxy(Object.create(DOMTokenList.prototype), {
      get(target, name, receiver) {
        const position = index(name);
        if (position === undefined) return Reflect.get(target, name, receiver);
        return tokens(receiver)[position];
      },
      has(target, name) {
        const position = index(name);
        if (position === undefined) return Reflect.has(target, name);
        return position < tokens(list).length;
      },
      ownKeys(target) {
        return [...tokens(list).keys()].map(String).concat(Reflect.ownKeys(target));
      },
      getOwnPropertyDescriptor(target, name) {
        const position = index(name);
        if (position === undefined) return Reflect.getOwnPropertyDescriptor(target, name);
        const value = tokens(list)[position];
        if (value === undefined) return undefined;
        return { value, writable: false, enumerable: true, configurable: true };
      },
      set(target, name, value, receiver) {
        if (index(name) !== undefined) return false;
        return Reflect.set(target, name, value, receiver);
      },
      defineProperty(target, name, descriptor) {
        if (index(name) !== undefined) return false;
        return Reflect.defineProperty(target, name, descriptor);
      },
      // A token's index cannot be deleted, having no deleter.
      // https://webidl.spec.whatwg.org/#legacy-platform-object-delete
      deleteProperty(target, name) {
        const position = index(name);
        if (position !== undefined) return position >= tokens(list).length;
        return Reflect.deleteProperty(target, name);
      },
      // https://webidl.spec.whatwg.org/#legacy-platform-object-preventextensions
      preventExtensions() { return false; },
    });
    lists.set(list, { element, attribute, supported });
    byAttribute.set(attribute, list);
    return list;
  };

  bindings.expose("DOMTokenList", DOMTokenList);
})
