// URLSearchParams, standing alone or as a URL's query object, which it updates when its
// list changes (see URL.js). Defined only when the page gives form encodings, which parse
// and serialize its list.
// https://url.spec.whatwg.org/#interface-urlsearchparams
(function (native, bindings) {
  "use strict";

  const lists = bindings.sharedWeakMap("urlSearchParamsLists");

  // For the Body mixin, which reads the list of a URLSearchParams body.
  bindings.urlSearchParamsList = (object) => lists.get(object);

  if (!native.hasFormEncoding()) return;

  function list(params) {
    const found = lists.get(params);
    if (found === undefined) throw new TypeError("Illegal invocation");
    return found;
  }

  // The init argument: a sequence of pairs, a record, or a string.
  function initialList(init) {
    if ((typeof init === "object" && init !== null) || typeof init === "function") {
      const iterator = init[Symbol.iterator];
      if (iterator !== undefined && iterator !== null) {
        if (typeof iterator !== "function") throw new TypeError("Not iterable");
        return Array.from({ [Symbol.iterator]: () => iterator.call(init) }, (pair) => {
          if ((typeof pair !== "object" || pair === null) && typeof pair !== "function") {
            throw new TypeError("Each pair must be a sequence");
          }
          const items = Array.from(pair, bindings.usvString);
          if (items.length !== 2) throw new TypeError("Each pair must have two items");
          return items;
        });
      }
      // A record: two keys that convert to the same string are one entry, where the first
      // was, with the last one's value.
      // https://webidl.spec.whatwg.org/#es-record
      const record = new Map();
      for (const key of Reflect.ownKeys(init)) {
        const descriptor = Reflect.getOwnPropertyDescriptor(init, key);
        if (descriptor === undefined || !descriptor.enumerable) continue;
        if (typeof key === "symbol") throw new TypeError("A record key cannot be a symbol");
        record.set(bindings.usvString(key), bindings.usvString(init[key]));
      }
      return Array.from(record);
    }
    let string = bindings.usvString(init);
    if (string.startsWith("?")) string = string.slice(1);
    return bindings.parseURLEncoded(bindings.utf8Encode(string));
  }

  // The update steps of a URL's query object: what each list that belongs to a URL runs
  // after it changes, given the list's serialization.
  const updateSteps = new WeakMap();

  // https://url.spec.whatwg.org/#concept-urlsearchparams-update
  function update(params) {
    const steps = updateSteps.get(params);
    if (steps !== undefined) steps(bindings.serializeURLEncoded(list(params)));
  }

  // A URL's query, parsed as it is: unlike the constructor's string, one leading "?" is
  // data, since a query may start with one.
  const parsedQuery = (query) => bindings.parseURLEncoded(bindings.utf8Encode(query));

  // For URL: a URLSearchParams whose list is its query, and which runs `steps` with the
  // list's serialization whenever the list changes.
  bindings.makeURLQueryObject = function (query, steps) {
    const params = Object.create(URLSearchParams.prototype);
    lists.set(params, parsedQuery(query));
    updateSteps.set(params, steps);
    return params;
  };

  // For URL: a query object's list, parsed again from the URL's new query.
  bindings.resetURLQueryObject = (params, query) => lists.set(params, parsedQuery(query));

  function needs(count, given, method) {
    if (given < count) throw new TypeError(`URLSearchParams.${method} needs ${count} arguments`);
  }

  // Whether an entry matches a name, and the value when one was given.
  function matches(tuple, name, value) {
    return tuple[0] === name && (value === undefined || tuple[1] === value);
  }

  class URLSearchParams {
    constructor(init = "") {
      lists.set(this, initialList(init));
    }

    get size() { return list(this).length; }

    append(name, value) {
      needs(2, arguments.length, "append");
      list(this).push([bindings.usvString(name), bindings.usvString(value)]);
      update(this);
    }

    delete(name, value = undefined) {
      needs(1, arguments.length, "delete");
      const tuples = list(this);
      const key = bindings.usvString(name);
      const wanted = value === undefined ? undefined : bindings.usvString(value);
      for (let index = tuples.length - 1; index >= 0; index--) {
        if (matches(tuples[index], key, wanted)) tuples.splice(index, 1);
      }
      update(this);
    }

    get(name) {
      needs(1, arguments.length, "get");
      const key = bindings.usvString(name);
      const found = list(this).find((tuple) => tuple[0] === key);
      return found === undefined ? null : found[1];
    }

    getAll(name) {
      needs(1, arguments.length, "getAll");
      const key = bindings.usvString(name);
      return list(this).filter((tuple) => tuple[0] === key).map((tuple) => tuple[1]);
    }

    has(name, value = undefined) {
      needs(1, arguments.length, "has");
      const key = bindings.usvString(name);
      const wanted = value === undefined ? undefined : bindings.usvString(value);
      return list(this).some((tuple) => matches(tuple, key, wanted));
    }

    set(name, value) {
      needs(2, arguments.length, "set");
      const tuples = list(this);
      const key = bindings.usvString(name);
      const replacement = [key, bindings.usvString(value)];
      const first = tuples.findIndex((tuple) => tuple[0] === key);
      if (first === -1) {
        tuples.push(replacement);
      } else {
        tuples[first] = replacement;
        for (let index = tuples.length - 1; index > first; index--) {
          if (tuples[index][0] === key) tuples.splice(index, 1);
        }
      }
      update(this);
    }

    // A stable sort by name, comparing code units.
    sort() {
      const tuples = list(this);
      const sorted = tuples.slice().sort((left, right) => {
        if (left[0] === right[0]) return 0;
        return left[0] < right[0] ? -1 : 1;
      });
      tuples.splice(0, tuples.length, ...sorted);
      update(this);
    }

    toString() { return bindings.serializeURLEncoded(list(this)); }
  }
  bindings.definePairIterable(URLSearchParams, "URLSearchParams", list);
  Object.defineProperty(URLSearchParams.prototype, Symbol.toStringTag, {
    value: "URLSearchParams", configurable: true,
  });

  bindings.expose("URLSearchParams", URLSearchParams);
})
