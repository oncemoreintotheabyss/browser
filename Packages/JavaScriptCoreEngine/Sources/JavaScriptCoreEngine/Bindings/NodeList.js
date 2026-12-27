// NodeList and HTMLCollection, live or a static snapshot of the nodes they held when made.
// Each is a legacy platform object: a proxy gives it the indexed properties of its nodes, and an
// HTMLCollection the named properties of its elements, with Web IDL's internal methods for an
// object that has getters for them and no setters.
// https://dom.spec.whatwg.org/#interface-nodelist
// https://dom.spec.whatwg.org/#interface-htmlcollection
// https://webidl.spec.whatwg.org/#es-legacy-platform-objects
(function (native, bindings) {
  "use strict";

  // Each collection's function that gives its nodes: the same array for a snapshot, the
  // nodes it holds now for a live collection.
  const contents = new WeakMap();
  const items = (list) => {
    const nodesOf = contents.get(list);
    if (nodesOf === undefined) throw new TypeError("Illegal invocation");
    return nodesOf();
  };
  bindings.collectionItems = items;

  // A property name that is an array index, as a number; undefined for any other name.
  // https://webidl.spec.whatwg.org/#dfn-array-index-property-name
  function index(name) {
    if (typeof name !== "string" || !/^(0|[1-9][0-9]*)$/.test(name)) return undefined;
    const number = Number(name);
    return number < 4294967295 ? number : undefined;
  }

  // An HTMLCollection's element with `name` as its ID, or as the `name` of an HTML element.
  // https://dom.spec.whatwg.org/#dom-htmlcollection-nameditem-key
  function namedItem(nodes, name) {
    if (name === "") return null;
    return nodes.find((element) =>
      element.id === name ||
      (element.namespaceURI === "http://www.w3.org/1999/xhtml" && element.getAttribute("name") === name)
    ) ?? null;
  }

  // An HTMLCollection's supported property names: each element's ID, then its `name` when it
  // is an HTML element, in tree order, without repeats.
  // https://dom.spec.whatwg.org/#ref-for-dfn-supported-property-names
  function supportedNames(nodes) {
    const names = [];
    for (const element of nodes) {
      if (element.id !== "" && !names.includes(element.id)) names.push(element.id);
      const name = element.getAttribute("name");
      if (element.namespaceURI === "http://www.w3.org/1999/xhtml" && name !== null && name !== "" &&
          !names.includes(name)) {
        names.push(name);
      }
    }
    return names;
  }

  // A proxy over `target` that makes it a legacy platform object over the nodes `nodesOf`
  // gives, with named properties when `namedItemOf` is a function that finds the item a name
  // names among them, and an indexed property setter when `setIndex` is a function that takes
  // an index and a value.
  function legacyProxy(target, nodesOf, namedItemOf, setIndex = null) {
    // The named property visibility algorithm: a supported name the object and its prototype
    // chain do not have already.
    // https://webidl.spec.whatwg.org/#legacy-platform-object-property-visibility
    const namedProperty = (name) => {
      if (namedItemOf === null || typeof name !== "string" || index(name) !== undefined) return null;
      if (Reflect.has(target, name)) return null;
      return namedItemOf(nodesOf(), name);
    };
    const proxy = new Proxy(target, {
      get(target, name, receiver) {
        const position = index(name);
        if (position !== undefined) return nodesOf()[position];
        return namedProperty(name) ?? Reflect.get(target, name, receiver);
      },
      has(target, name) {
        const position = index(name);
        if (position !== undefined) return position < nodesOf().length;
        return namedProperty(name) !== null || Reflect.has(target, name);
      },
      // https://webidl.spec.whatwg.org/#legacy-platform-object-ownpropertykeys
      ownKeys(target) {
        const nodes = nodesOf();
        const names = namedItemOf === null
          ? [] : supportedNames(nodes).filter((name) => namedProperty(name) !== null);
        return [...nodes.keys()].map(String).concat(names, Reflect.ownKeys(target));
      },
      // Indices are enumerable, and writable only with a setter; named properties are
      // read-only and, as HTMLCollection is [LegacyUnenumerableNamedProperties], not enumerable.
      // https://webidl.spec.whatwg.org/#LegacyPlatformObjectGetOwnProperty
      getOwnPropertyDescriptor(target, name) {
        const position = index(name);
        if (position !== undefined) {
          const nodes = nodesOf();
          if (position >= nodes.length) return undefined;
          const writable = setIndex !== null;
          return { value: nodes[position], writable, enumerable: true, configurable: true };
        }
        const element = namedProperty(name);
        if (element !== null) return { value: element, writable: false, enumerable: false, configurable: true };
        return Reflect.getOwnPropertyDescriptor(target, name);
      },
      // An index goes through the indexed setter, or without one cannot be set, which throws
      // in strict mode, as does a supported name; a symbol or any other name is an ordinary
      // property.
      // https://webidl.spec.whatwg.org/#legacy-platform-object-set
      set(target, name, value, receiver) {
        const position = index(name);
        if (position !== undefined && setIndex !== null && receiver === proxy) {
          setIndex(position, value);
          return true;
        }
        if (position !== undefined || namedProperty(name) !== null) return false;
        return Reflect.set(target, name, value, receiver);
      },
      // Defining an index is setting it, with a value rather than an accessor.
      // https://webidl.spec.whatwg.org/#legacy-platform-object-defineownproperty
      defineProperty(target, name, descriptor) {
        const position = index(name);
        if (position !== undefined && setIndex !== null && !("get" in descriptor || "set" in descriptor)) {
          setIndex(position, descriptor.value);
          return true;
        }
        if (position !== undefined || namedProperty(name) !== null) return false;
        return Reflect.defineProperty(target, name, descriptor);
      },
      // https://webidl.spec.whatwg.org/#legacy-platform-object-delete
      deleteProperty(target, name) {
        const position = index(name);
        if (position !== undefined) return position >= nodesOf().length;
        if (namedProperty(name) !== null) return false;
        return Reflect.deleteProperty(target, name);
      },
      // https://webidl.spec.whatwg.org/#legacy-platform-object-preventextensions
      preventExtensions() { return false; },
    });
    return proxy;
  }
  bindings.legacyProxy = legacyProxy;

  // A collection with `prototype` over the nodes `nodesOf` gives, a legacy platform object.
  function collection(prototype, nodesOf, namedItemOf, setIndex = null) {
    const proxy = legacyProxy(Object.create(prototype), nodesOf, namedItemOf, setIndex);
    contents.set(proxy, nodesOf);
    return proxy;
  }
  bindings.legacyCollection = collection;
  bindings.htmlCollectionNamedItem = namedItem;
  // A live HTMLCollection over the handles `handlesOf` gives.
  bindings.liveHTMLCollection = (handlesOf) =>
    collection(bindings.interfaces.HTMLCollection.prototype, () => handlesOf().map(bindings.wrap), namedItem);

  class NodeList {
    constructor() { bindings.illegalConstructor(); }

    get length() { return items(this).length; }
    item(index) { return items(this)[index >>> 0] ?? null; }
    forEach(callback, thisArgument) {
      items(this).forEach((node, index) => callback.call(thisArgument, node, index, this));
    }
    entries() { return items(this).entries(); }
    keys() { return items(this).keys(); }
    values() { return items(this).values(); }
    [Symbol.iterator]() { return items(this).values(); }
  }

  class HTMLCollection {
    constructor() { bindings.illegalConstructor(); }

    get length() { return items(this).length; }
    item(index) { return items(this)[index >>> 0] ?? null; }
    namedItem(name) { return namedItem(items(this), `${name}`); }
    [Symbol.iterator]() { return items(this).values(); }
  }

  // Static collections, of the nodes `handles` holds: `querySelectorAll()`'s, and the named
  // items of an HTMLAllCollection.
  bindings.nodeList = (handles) => {
    const nodes = handles.map(bindings.wrap);
    return collection(NodeList.prototype, () => nodes, null);
  };
  bindings.htmlCollection = (handles) => {
    const nodes = handles.map(bindings.wrap);
    return collection(HTMLCollection.prototype, () => nodes, namedItem);
  };

  // The nodes `handlesOf` gives, found again only once the tree has changed since the last
  // read, so that indexing a collection in a loop does not run its query each time (see
  // Decisions).
  function followingTheTree(handlesOf) {
    let count = null;
    let nodes = [];
    return () => {
      const now = native.mutationCount();
      if (now !== count) {
        nodes = handlesOf().map(bindings.wrap);
        count = now;
      }
      return nodes;
    };
  }

  // Live collections over the handles `handlesOf` gives, which depend on nothing but the tree.
  bindings.treeNodeList = (handlesOf) => collection(NodeList.prototype, followingTheTree(handlesOf), null);
  bindings.treeHTMLCollection = (handlesOf) =>
    collection(HTMLCollection.prototype, followingTheTree(handlesOf), namedItem);

  // The collection `make` makes for `object`, made once and the same object after: an
  // attribute that is [SameObject].
  const sameObjects = new WeakMap();
  bindings.sameObject = function (object, key, make) {
    let made = sameObjects.get(object);
    if (made === undefined) {
      made = new Map();
      sameObjects.set(object, made);
    }
    if (!made.has(key)) made.set(key, make());
    return made.get(key);
  };
  bindings.expose("NodeList", NodeList);
  bindings.expose("HTMLCollection", HTMLCollection);
})
