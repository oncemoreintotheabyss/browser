// HTMLAllCollection and Document's all: the document's elements in tree order, live, with
// indexed and named properties through a proxy. JavaScriptCore's API cannot make an object
// [LegacyFalsy], so document.all is truthy and its typeof is "object", and it has no legacy
// caller.
// https://html.spec.whatwg.org/multipage/common-dom-interfaces.html#the-htmlallcollection-interface
(function (native, bindings) {
  "use strict";

  const { Document } = bindings.interfaces;
  const HTML = "http://www.w3.org/1999/xhtml";

  // The elements whose name attribute names them in the collection.
  // https://html.spec.whatwg.org/multipage/common-dom-interfaces.html#all-named-elements
  const allNamed = new Set([
    "a", "button", "embed", "form", "frame", "frameset", "iframe", "img", "input", "map",
    "meta", "object", "select", "textarea",
  ]);

  const documents = new WeakMap();
  function elementsOf(collection) {
    const document = documents.get(collection);
    if (document === undefined) throw new TypeError("Illegal invocation");
    return native.getElementsByTagName(bindings.handle(document), "*").map(bindings.wrap);
  }

  const nameOf = (element) =>
    element.namespaceURI === HTML && allNamed.has(element.localName) ? element.getAttribute("name") : null;

  // https://html.spec.whatwg.org/multipage/common-dom-interfaces.html#concept-get-all-named
  function named(collection, name) {
    if (name === "") return null;
    const matches = elementsOf(collection).filter((element) =>
      element.id === name || nameOf(element) === name);
    if (matches.length === 0) return null;
    if (matches.length === 1) return matches[0];
    return bindings.htmlCollection(matches.map(bindings.handle));
  }

  // https://html.spec.whatwg.org/multipage/common-dom-interfaces.html#dom-htmlallcollection-nameditem
  function supportedNames(collection) {
    const names = new Set();
    for (const element of elementsOf(collection)) {
      if (element.id !== "") names.add(element.id);
      const name = nameOf(element);
      if (name !== null && name !== "") names.add(name);
    }
    return [...names];
  }

  const isArrayIndex = (key) => typeof key === "string" && key !== "4294967295" && String(key >>> 0) === key;

  class HTMLAllCollection {
    constructor() { bindings.illegalConstructor(); }

    get length() { return elementsOf(this).length; }
    namedItem(name) {
      if (arguments.length < 1) throw new TypeError("namedItem needs 1 argument");
      return named(this, String(name));
    }
    // https://html.spec.whatwg.org/multipage/common-dom-interfaces.html#dom-htmlallcollection-item
    item(nameOrIndex) {
      if (nameOrIndex === undefined) return null;
      const key = String(nameOrIndex);
      if (isArrayIndex(key)) return elementsOf(this)[Number(key)] ?? null;
      return named(this, key);
    }
    [Symbol.iterator]() { return elementsOf(this).values(); }
  }
  Object.defineProperty(HTMLAllCollection.prototype, Symbol.toStringTag, {
    value: "HTMLAllCollection", configurable: true
  });

  // An own property the collection exposes for `key`: an element by index, enumerable, or one
  // or more by name, not, when no member of the prototype chain has that name.
  function exposed(collection, target, key) {
    if (typeof key !== "string") return undefined;
    if (isArrayIndex(key)) {
      const element = elementsOf(collection)[Number(key)];
      return element === undefined ? undefined : { value: element, enumerable: true };
    }
    if (key in target) return undefined;
    const value = named(collection, key);
    return value === null ? undefined : { value, enumerable: false };
  }

  function makeCollection(document) {
    const target = Object.create(HTMLAllCollection.prototype);
    const collection = new Proxy(target, {
      get(target, key, receiver) {
        const own = exposed(collection, target, key);
        return own === undefined ? Reflect.get(target, key, receiver) : own.value;
      },
      has(target, key) {
        return exposed(collection, target, key) !== undefined || Reflect.has(target, key);
      },
      getOwnPropertyDescriptor(target, key) {
        const own = exposed(collection, target, key);
        if (own === undefined) return Reflect.getOwnPropertyDescriptor(target, key);
        return { value: own.value, writable: false, enumerable: own.enumerable, configurable: true };
      },
      ownKeys(target) {
        const indices = elementsOf(collection).map((element, index) => String(index));
        const names = supportedNames(collection).filter((name) => !(name in target));
        return [...indices, ...names, ...Reflect.ownKeys(target)];
      },
      set(target, key, value, receiver) {
        if (exposed(collection, target, key) !== undefined) return false;
        return Reflect.set(target, key, value, receiver);
      },
      defineProperty(target, key, descriptor) {
        if (isArrayIndex(key)) return false;
        return Reflect.defineProperty(target, key, descriptor);
      },
      deleteProperty(target, key) {
        if (exposed(collection, target, key) !== undefined) return false;
        return Reflect.deleteProperty(target, key);
      },
    });
    documents.set(collection, document);
    return collection;
  }

  const collections = new WeakMap();
  Object.defineProperty(Document.prototype, "all", {
    get() {
      if (!(this instanceof Document)) throw new TypeError("Illegal invocation");
      if (!collections.has(this)) collections.set(this, makeCollection(this));
      return collections.get(this);
    },
    enumerable: true,
    configurable: true
  });

  bindings.expose("HTMLAllCollection", HTMLAllCollection);
})
