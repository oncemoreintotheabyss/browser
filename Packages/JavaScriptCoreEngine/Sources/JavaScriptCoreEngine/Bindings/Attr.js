// Attr and NamedNodeMap: an element's attributes as nodes, Element's …AttributeNode…
// methods, and Document's createAttribute() and createAttributeNS().
// https://dom.spec.whatwg.org/#interface-attr
// https://dom.spec.whatwg.org/#interface-namednodemap
(function (native, bindings) {
  "use strict";

  const node = (object) => bindings.handle(object);
  const wrapNode = bindings.wrap;

  // An Attr is not one of the tree's nodes, so its handles and wrappers are its own.
  const handles = new WeakMap();
  const wrappers = new Map();

  const attribute = (object) => {
    const handle = handles.get(object);
    if (handle === undefined) throw new TypeError("Argument is not an Attr");
    return handle;
  };

  function wrap(handle) {
    if (handle === null || handle === undefined) return null;
    let wrapper = wrappers.get(handle);
    if (wrapper !== undefined) return wrapper;
    wrapper = Object.create(Attr.prototype);
    handles.set(wrapper, handle);
    wrappers.set(handle, wrapper);
    return wrapper;
  }

  function needs(count, name, args) {
    if (args.length < count) throw new TypeError(`${name} needs ${count} arguments`);
  }

  // A namespace argument: null, undefined, and the empty string are null.
  function namespaceOrNull(namespace) {
    if (namespace === null || namespace === undefined) return null;
    const string = String(namespace);
    return string === "" ? null : string;
  }

  // A `DOMString?` argument: null and undefined are null.
  const stringOrNull = (value) => value === null || value === undefined ? null : String(value);

  const emptyList = () => bindings.nodeList([]);

  // The handle of an Attr, or undefined for anything else, for Node's methods that take one.
  bindings.attributeHandle = (object) => handles.get(object);

  class Attr extends bindings.interfaces.Node {
    constructor() { bindings.illegalConstructor(); }

    get namespaceURI() { return native.attributeNamespace(attribute(this)); }
    get prefix() { return native.attributePrefix(attribute(this)); }
    get localName() { return native.attributeLocalName(attribute(this)); }
    get name() {
      const prefix = this.prefix;
      return prefix === null ? this.localName : `${prefix}:${this.localName}`;
    }
    get value() { return native.attributeValue(attribute(this)); }
    set value(value) { native.setAttributeValue(attribute(this), String(value)); }
    get ownerElement() { return wrapNode(native.attributeOwnerElement(attribute(this))); }
    get specified() { attribute(this); return true; }

    // Node's members, as an Attr answers them.
    get nodeType() { attribute(this); return 2; }
    get nodeName() { return this.name; }
    get nodeValue() { return this.value; }
    set nodeValue(value) { this.value = value === null ? "" : value; }
    get textContent() { return this.value; }
    set textContent(value) { this.value = value === null ? "" : value; }
    get ownerDocument() { return wrapNode(native.attributeDocument(attribute(this))); }
    get baseURI() { return this.ownerDocument.baseURI; }
    get parentNode() { attribute(this); return null; }
    get parentElement() { attribute(this); return null; }
    get childNodes() { attribute(this); return emptyList(); }
    get firstChild() { attribute(this); return null; }
    get lastChild() { attribute(this); return null; }
    get previousSibling() { attribute(this); return null; }
    get nextSibling() { attribute(this); return null; }
    get isConnected() { attribute(this); return false; }
    hasChildNodes() { attribute(this); return false; }
    getRootNode() { attribute(this); return this; }
    contains(other) { attribute(this); return other === this; }
    isEqualNode(other) {
      const handle = attribute(this);
      const otherHandle = handles.get(other);
      return otherHandle === undefined ? false : native.attributeIsEqualNode(handle, otherHandle);
    }
    lookupPrefix(namespace) {
      return native.attributeLookupPrefix(attribute(this), stringOrNull(namespace));
    }
    lookupNamespaceURI(prefix) {
      return native.attributeLookupNamespaceURI(attribute(this), stringOrNull(prefix));
    }
    isDefaultNamespace(namespace) {
      return native.attributeIsDefaultNamespace(attribute(this), stringOrNull(namespace));
    }
    cloneNode() {
      const document = this.ownerDocument;
      const copy = this.namespaceURI === null
        ? document.createAttribute(this.localName)
        : document.createAttributeNS(this.namespaceURI, this.name);
      copy.value = this.value;
      return copy;
    }
  }

  // One map per element, as `attributes` returns the same object each time.
  const elements = new WeakMap();
  const element = (map) => {
    const owner = elements.get(map);
    if (owner === undefined) throw new TypeError("Illegal invocation");
    return owner;
  };

  class NamedNodeMap {
    constructor() { bindings.illegalConstructor(); }

    get length() { return native.attributeCount(node(element(this))); }
    item(index) { return wrap(native.attributeNodeAt(node(element(this)), index >>> 0)); }
    getNamedItem(qualifiedName) {
      return wrap(native.attributeNode(node(element(this)), String(qualifiedName)));
    }
    getNamedItemNS(namespace, localName) {
      return wrap(native.attributeNodeNS(node(element(this)), namespaceOrNull(namespace), String(localName)));
    }
    setNamedItem(attr) { return element(this).setAttributeNode(attr); }
    setNamedItemNS(attr) { return element(this).setAttributeNodeNS(attr); }
    removeNamedItem(qualifiedName) {
      return wrap(native.removeNamedAttributeNode(node(element(this)), String(qualifiedName)));
    }
    removeNamedItemNS(namespace, localName) {
      return wrap(native.removeAttributeNodeNS(node(element(this)), namespaceOrNull(namespace), String(localName)));
    }
  }
  Object.defineProperty(NamedNodeMap.prototype, Symbol.iterator, {
    value: Array.prototype.values, writable: true, configurable: true,
  });

  const isArrayIndex = (key) => typeof key === "string" && String(Number(key) >>> 0) === key && key !== "4294967295";

  // An own property the map exposes for `key`: an Attr by index, enumerable, or by qualified
  // name, not, when no member of the prototype chain has that name.
  // https://dom.spec.whatwg.org/#interface-namednodemap
  function exposed(map, target, key) {
    if (typeof key !== "string") return undefined;
    if (isArrayIndex(key)) {
      const value = map.item(Number(key));
      return value === null ? undefined : { value, enumerable: true };
    }
    if (key in target) return undefined;
    const value = map.getNamedItem(key);
    return value === null ? undefined : { value, enumerable: false };
  }

  function makeMap(owner) {
    const target = Object.create(NamedNodeMap.prototype);
    elements.set(target, owner);
    const map = new Proxy(target, {
      get(target, key, receiver) {
        const own = exposed(map, target, key);
        return own === undefined ? Reflect.get(target, key, receiver) : own.value;
      },
      has(target, key) {
        return exposed(map, target, key) !== undefined || Reflect.has(target, key);
      },
      getOwnPropertyDescriptor(target, key) {
        const own = exposed(map, target, key);
        if (own === undefined) return Reflect.getOwnPropertyDescriptor(target, key);
        return { value: own.value, writable: false, enumerable: own.enumerable, configurable: true };
      },
      ownKeys(target) {
        const indices = Array.from({ length: map.length }, (_, index) => String(index));
        const names = native.attributeQualifiedNames(node(owner)).filter((name) => !(name in target));
        return [...indices, ...new Set(names), ...Reflect.ownKeys(target)];
      },
      set(target, key, value, receiver) {
        if (exposed(map, target, key) !== undefined) return false;
        return Reflect.set(target, key, value, receiver);
      },
      defineProperty(target, key, descriptor) {
        if (exposed(map, target, key) !== undefined) return false;
        return Reflect.defineProperty(target, key, descriptor);
      },
      deleteProperty(target, key) {
        if (exposed(map, target, key) !== undefined) return false;
        return Reflect.deleteProperty(target, key);
      },
    });
    elements.set(map, owner);
    return map;
  }

  const maps = new WeakMap();
  const Element = bindings.interfaces.Element;
  const elementMembers = {
    get attributes() {
      node(this);
      if (!maps.has(this)) maps.set(this, makeMap(this));
      return maps.get(this);
    },
    getAttributeNode(qualifiedName) {
      needs(1, "getAttributeNode", arguments);
      return wrap(native.attributeNode(node(this), String(qualifiedName)));
    },
    getAttributeNodeNS(namespace, localName) {
      needs(2, "getAttributeNodeNS", arguments);
      return wrap(native.attributeNodeNS(node(this), namespaceOrNull(namespace), String(localName)));
    },
    setAttributeNode(attr) {
      return wrap(native.setAttributeNode(node(this), attribute(attr)));
    },
    setAttributeNodeNS(attr) {
      return wrap(native.setAttributeNode(node(this), attribute(attr)));
    },
    removeAttributeNode(attr) {
      native.removeAttributeNode(node(this), attribute(attr));
      return attr;
    },
  };
  for (const name of Object.keys(elementMembers)) {
    const descriptor = Object.getOwnPropertyDescriptor(elementMembers, name);
    Object.defineProperty(Element.prototype, name, { ...descriptor, enumerable: true, configurable: true });
  }

  const Document = bindings.interfaces.Document;
  const documentMembers = {
    createAttribute(localName) {
      needs(1, "createAttribute", arguments);
      return wrap(native.createAttribute(node(this), String(localName)));
    },
    createAttributeNS(namespace, qualifiedName) {
      needs(2, "createAttributeNS", arguments);
      return wrap(native.createAttributeNS(node(this), namespaceOrNull(namespace), String(qualifiedName)));
    },
  };
  for (const [name, value] of Object.entries(documentMembers)) {
    Object.defineProperty(Document.prototype, name, { value, writable: true, enumerable: true, configurable: true });
  }

  Object.defineProperty(Attr.prototype, Symbol.toStringTag, { value: "Attr", configurable: true });
  bindings.expose("Attr", Attr);
  bindings.expose("NamedNodeMap", NamedNodeMap);
})
