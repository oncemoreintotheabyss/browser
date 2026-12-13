// URLSearchParams, standing alone: there is no URL object to update yet.
// https://url.spec.whatwg.org/#interface-urlsearchparams
(function (native, bindings) {
  "use strict";

  const lists = new WeakMap();

  function list(params) {
    const found = lists.get(params);
    if (found === undefined) throw new TypeError("Illegal invocation");
    return found;
  }

  // https://url.spec.whatwg.org/#percent-decode
  function percentDecode(bytes) {
    const output = [];
    const isHex = (byte) => /[0-9A-Fa-f]/.test(String.fromCharCode(byte));
    for (let index = 0; index < bytes.length; index++) {
      const byte = bytes[index];
      if (byte === 0x25 && index + 2 < bytes.length && isHex(bytes[index + 1]) && isHex(bytes[index + 2])) {
        output.push(parseInt(String.fromCharCode(bytes[index + 1], bytes[index + 2]), 16));
        index += 2;
      } else {
        output.push(byte);
      }
    }
    return new Uint8Array(output);
  }

  // https://url.spec.whatwg.org/#concept-urlencoded-parser
  bindings.parseURLEncoded = function (bytes) {
    const tuples = [];
    let start = 0;
    while (start <= bytes.length) {
      let end = bytes.indexOf(0x26, start);
      if (end === -1) end = bytes.length;
      const sequence = bytes.subarray(start, end);
      start = end + 1;
      if (sequence.length === 0) continue;
      let equals = sequence.indexOf(0x3D);
      if (equals === -1) equals = sequence.length;
      const plus = (part) => part.map((byte) => (byte === 0x2B ? 0x20 : byte));
      const name = plus(sequence.slice(0, equals));
      const value = plus(sequence.slice(Math.min(equals + 1, sequence.length)));
      tuples.push([bindings.utf8DecodeWithoutBOM(percentDecode(name)),
        bindings.utf8DecodeWithoutBOM(percentDecode(value))]);
    }
    return tuples;
  };

  // https://url.spec.whatwg.org/#concept-urlencoded-serializer
  function encode(string) {
    let output = "";
    for (const byte of bindings.utf8Encode(string)) {
      if (byte === 0x20) output += "+";
      else if (/[A-Za-z0-9*\-._]/.test(String.fromCharCode(byte))) output += String.fromCharCode(byte);
      else output += "%" + byte.toString(16).toUpperCase().padStart(2, "0");
    }
    return output;
  }
  bindings.serializeURLEncoded = (tuples) =>
    tuples.map(([name, value]) => `${encode(name)}=${encode(value)}`).join("&");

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
      const tuples = [];
      for (const key of Reflect.ownKeys(init)) {
        const descriptor = Reflect.getOwnPropertyDescriptor(init, key);
        if (descriptor === undefined || !descriptor.enumerable) continue;
        if (typeof key === "symbol") throw new TypeError("A record key cannot be a symbol");
        tuples.push([bindings.usvString(key), bindings.usvString(init[key])]);
      }
      return tuples;
    }
    let string = bindings.usvString(init);
    if (string.startsWith("?")) string = string.slice(1);
    return bindings.parseURLEncoded(bindings.utf8Encode(string));
  }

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
    }

    delete(name, value = undefined) {
      needs(1, arguments.length, "delete");
      const tuples = list(this);
      const key = bindings.usvString(name);
      const wanted = value === undefined ? undefined : bindings.usvString(value);
      for (let index = tuples.length - 1; index >= 0; index--) {
        if (matches(tuples[index], key, wanted)) tuples.splice(index, 1);
      }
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
        return;
      }
      tuples[first] = replacement;
      for (let index = tuples.length - 1; index > first; index--) {
        if (tuples[index][0] === key) tuples.splice(index, 1);
      }
    }

    // A stable sort by name, comparing code units.
    sort() {
      const tuples = list(this);
      const sorted = tuples.slice().sort((left, right) => {
        if (left[0] === right[0]) return 0;
        return left[0] < right[0] ? -1 : 1;
      });
      tuples.splice(0, tuples.length, ...sorted);
    }

    toString() { return bindings.serializeURLEncoded(list(this)); }
  }
  bindings.definePairIterable(URLSearchParams, "URLSearchParams", list);
  Object.defineProperty(URLSearchParams.prototype, Symbol.toStringTag, {
    value: "URLSearchParams", configurable: true,
  });

  bindings.urlSearchParamsList = (object) => lists.get(object);

  bindings.expose("URLSearchParams", URLSearchParams);
})
