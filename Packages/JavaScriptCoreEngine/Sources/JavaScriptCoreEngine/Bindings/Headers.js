// Headers, over the page's Fetch header rules. Defined only when the page gives them.
// https://fetch.spec.whatwg.org/#headers-class
(function (native, bindings) {
  "use strict";

  if (!native.hasHeaderRules()) return;

  // Each Headers object's header list (an array of [name, value]) and guard.
  const states = new WeakMap();

  function state(headers) {
    const found = states.get(headers);
    if (found === undefined) throw new TypeError("Illegal invocation");
    return found;
  }

  // https://webidl.spec.whatwg.org/#es-ByteString
  function byteString(value) {
    // ToString, which throws for a symbol where String() would not.
    const string = `${value}`;
    for (let index = 0; index < string.length; index++) {
      if (string.charCodeAt(index) > 0xFF) {
        throw new TypeError("Not a ByteString: " + JSON.stringify(string));
      }
    }
    return string;
  }

  const lowercase = (name) => name.replace(/[A-Z]/g, (letter) => letter.toLowerCase());
  const flat = (list) => list.flat();

  function contains(list, name) {
    const lowered = lowercase(name);
    return list.some((header) => lowercase(header[0]) === lowered);
  }

  function get(list, name) {
    return native.headerListGet(flat(list), name);
  }

  function remove(list, name) {
    const lowered = lowercase(name);
    for (let index = list.length - 1; index >= 0; index--) {
      if (lowercase(list[index][0]) === lowered) list.splice(index, 1);
    }
  }

  // https://fetch.spec.whatwg.org/#concept-header-list-set
  function set(list, name, value) {
    const lowered = lowercase(name);
    const first = list.findIndex((header) => lowercase(header[0]) === lowered);
    if (first === -1) {
      list.push([name, value]);
      return;
    }
    list[first][1] = value;
    for (let index = list.length - 1; index > first; index--) {
      if (lowercase(list[index][0]) === lowered) list.splice(index, 1);
    }
  }

  // https://fetch.spec.whatwg.org/#concept-headers-remove-privileged-no-cors-request-headers
  function removePrivilegedNoCORSHeaders(list) {
    for (let index = list.length - 1; index >= 0; index--) {
      if (native.isPrivilegedNoCORSRequestHeaderName(list[index][0])) list.splice(index, 1);
    }
  }

  // https://fetch.spec.whatwg.org/#headers-validate
  function validate(headers, name, value) {
    if (!native.isHeaderName(name)) throw new TypeError("Invalid header name: " + name);
    if (!native.isHeaderValue(value)) throw new TypeError("Invalid header value: " + value);
    const { guard } = state(headers);
    if (guard === "immutable") throw new TypeError("Headers are immutable");
    if (guard === "request" && native.isForbiddenRequestHeader(name, value)) return false;
    if (guard === "response" && native.isForbiddenResponseHeaderName(name)) return false;
    return true;
  }

  // https://fetch.spec.whatwg.org/#concept-headers-append
  function append(headers, name, value) {
    value = native.normalizeHeaderValue(value);
    if (!validate(headers, name, value)) return;
    const { list, guard } = state(headers);
    if (guard === "request-no-cors") {
      const existing = get(list, name);
      const combined = existing === null ? value : existing + ", " + value;
      if (!native.isNoCORSSafelistedRequestHeader(name, combined)) return;
    }
    list.push([name, value]);
    if (guard === "request-no-cors") removePrivilegedNoCORSHeaders(list);
  }

  // https://fetch.spec.whatwg.org/#concept-headers-fill
  function fill(headers, init) {
    if (typeof init !== "object" && typeof init !== "function") {
      throw new TypeError("Headers init must be a sequence or a record");
    }
    const iteratorMethod = init[Symbol.iterator];
    if (iteratorMethod !== undefined && iteratorMethod !== null) {
      if (typeof iteratorMethod !== "function") throw new TypeError("Not iterable");
      const pairs = [];
      for (const header of init) {
        if (typeof header !== "object" && typeof header !== "function") {
          throw new TypeError("Each header must be a sequence");
        }
        const pair = Array.from(header, byteString);
        if (pair.length !== 2) throw new TypeError("Each header must be a name and a value");
        pairs.push(pair);
      }
      for (const [name, value] of pairs) append(headers, name, value);
      return;
    }
    // https://webidl.spec.whatwg.org/#es-record
    const entries = [];
    for (const key of Reflect.ownKeys(init)) {
      const descriptor = Reflect.getOwnPropertyDescriptor(init, key);
      if (descriptor === undefined || !descriptor.enumerable) continue;
      entries.push([byteString(key), byteString(init[key])]);
    }
    for (const [name, value] of entries) append(headers, name, value);
  }

  // https://fetch.spec.whatwg.org/#concept-header-list-sort-and-combine
  function pairs(headers) {
    const combined = native.headerListSortAndCombine(flat(state(headers).list));
    const result = [];
    for (let index = 0; index + 1 < combined.length; index += 2) {
      result.push([combined[index], combined[index + 1]]);
    }
    return result;
  }

  class Headers {
    constructor(init = undefined) {
      states.set(this, { list: [], guard: "none" });
      if (init !== undefined) fill(this, init);
    }

    append(name, value) {
      if (arguments.length < 2) throw new TypeError("append needs a name and a value");
      append(this, byteString(name), byteString(value));
    }

    delete(name) {
      if (arguments.length < 1) throw new TypeError("delete needs a name");
      name = byteString(name);
      if (!validate(this, name, "")) return;
      const { list, guard } = state(this);
      if (guard === "request-no-cors" && !native.isNoCORSSafelistedRequestHeaderName(name) &&
          !native.isPrivilegedNoCORSRequestHeaderName(name)) {
        return;
      }
      if (!contains(list, name)) return;
      remove(list, name);
      if (guard === "request-no-cors") removePrivilegedNoCORSHeaders(list);
    }

    get(name) {
      if (arguments.length < 1) throw new TypeError("get needs a name");
      name = byteString(name);
      if (!native.isHeaderName(name)) throw new TypeError("Invalid header name: " + name);
      return get(state(this).list, name);
    }

    getSetCookie() {
      return state(this).list
        .filter((header) => lowercase(header[0]) === "set-cookie")
        .map((header) => header[1]);
    }

    has(name) {
      if (arguments.length < 1) throw new TypeError("has needs a name");
      name = byteString(name);
      if (!native.isHeaderName(name)) throw new TypeError("Invalid header name: " + name);
      return contains(state(this).list, name);
    }

    set(name, value) {
      if (arguments.length < 2) throw new TypeError("set needs a name and a value");
      name = byteString(name);
      value = native.normalizeHeaderValue(byteString(value));
      if (!validate(this, name, value)) return;
      const { list, guard } = state(this);
      if (guard === "request-no-cors" && !native.isNoCORSSafelistedRequestHeader(name, value)) return;
      set(list, name, value);
      if (guard === "request-no-cors") removePrivilegedNoCORSHeaders(list);
    }

    forEach(callback, thisArgument = undefined) {
      if (typeof callback !== "function") throw new TypeError("forEach needs a function");
      for (let index = 0; index < pairs(this).length; index++) {
        const [name, value] = pairs(this)[index];
        callback.call(thisArgument, value, name, this);
      }
    }

    entries() { return makeIterator(this, "key+value"); }
    keys() { return makeIterator(this, "key"); }
    values() { return makeIterator(this, "value"); }
  }
  Object.defineProperty(Headers.prototype, Symbol.iterator, {
    value: Headers.prototype.entries, writable: true, configurable: true,
  });
  Object.defineProperty(Headers.prototype, Symbol.toStringTag, {
    value: "Headers", configurable: true,
  });

  // The default iterator, whose pairs are sorted and combined afresh at each step.
  // https://webidl.spec.whatwg.org/#es-default-iterator-object
  const iterators = new WeakMap();
  const iteratorPrototype = Object.create(
    Object.getPrototypeOf(Object.getPrototypeOf([][Symbol.iterator]())),
    {
      next: {
        value: function next() {
          const iteration = iterators.get(this);
          if (iteration === undefined) throw new TypeError("Illegal invocation");
          const current = pairs(iteration.target);
          if (iteration.index >= current.length) return { value: undefined, done: true };
          const [name, value] = current[iteration.index];
          iteration.index += 1;
          if (iteration.kind === "key") return { value: name, done: false };
          if (iteration.kind === "value") return { value, done: false };
          return { value: [name, value], done: false };
        },
        writable: true, enumerable: true, configurable: true,
      },
      [Symbol.toStringTag]: { value: "Headers Iterator", configurable: true },
    });

  function makeIterator(target, kind) {
    state(target);
    const iterator = Object.create(iteratorPrototype);
    iterators.set(iterator, { target, kind, index: 0 });
    return iterator;
  }

  // For Request and Response, which make Headers with a guard of their own.
  bindings.headersState = state;
  bindings.fillHeaders = fill;
  bindings.byteString = byteString;

  bindings.expose("Headers", Headers);
})
