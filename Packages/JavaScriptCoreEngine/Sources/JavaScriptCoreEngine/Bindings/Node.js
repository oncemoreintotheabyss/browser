// Node, and the wrappers that stand for the tree's nodes.
// https://dom.spec.whatwg.org/#interface-node
(function (native, bindings) {
  "use strict";

  const handles = new WeakMap();
  const wrappers = new Map();

  // The handle of a node's wrapper. Anything else is not a node.
  bindings.handle = function (object) {
    const handle = handles.get(object);
    if (handle === undefined) throw new TypeError("Argument is not a Node");
    return handle;
  };

  // The wrapper of the node with this handle when it has one, without making one.
  bindings.existingWrapper = (handle) => wrappers.get(handle);

  bindings.handleOrNull =(object) => (object === null || object === undefined ? null : bindings.handle(object));

  // The wrapper of the node with this handle: the same object every time.
  bindings.wrap = function (handle) {
    if (handle === null || handle === undefined) return null;
    let wrapper = wrappers.get(handle);
    if (wrapper !== undefined) return wrapper;
    const constructor = bindings.interfaces[native.interfaceName(handle)];
    return bindings.makeWrapper(constructor.prototype, handle);
  };

  // For the prototype of an interface whose objects are legacy platform objects, such as
  // HTMLFormElement, the function that makes a wrapper's proxy from its target and handle.
  bindings.legacyWrappers = new Map();

  // A new wrapper with `prototype` for the node with this handle, which has none yet: how a
  // constructor such as `new Text()` makes its node's wrapper, with the prototype of whatever
  // class it was called through.
  bindings.makeWrapper = function (prototype, handle) {
    const target = Object.create(prototype);
    const legacyWrapper = bindings.legacyWrappers.get(prototype);
    const wrapper = legacyWrapper === undefined ? target : legacyWrapper(target, handle);
    handles.set(wrapper, handle);
    wrappers.set(handle, wrapper);
    if (prototype === bindings.interfaces.Document?.prototype) bindings.noteDocument(wrapper, handle);
    return wrapper;
  };

  const nodeTypes = {
    ELEMENT_NODE: 1,
    ATTRIBUTE_NODE: 2,
    TEXT_NODE: 3,
    CDATA_SECTION_NODE: 4,
    ENTITY_REFERENCE_NODE: 5,
    ENTITY_NODE: 6,
    PROCESSING_INSTRUCTION_NODE: 7,
    COMMENT_NODE: 8,
    DOCUMENT_NODE: 9,
    DOCUMENT_TYPE_NODE: 10,
    DOCUMENT_FRAGMENT_NODE: 11,
    NOTATION_NODE: 12
  };

  // https://dom.spec.whatwg.org/#dom-node-document_position_disconnected
  const documentPositions = {
    DOCUMENT_POSITION_DISCONNECTED: 0x01,
    DOCUMENT_POSITION_PRECEDING: 0x02,
    DOCUMENT_POSITION_FOLLOWING: 0x04,
    DOCUMENT_POSITION_CONTAINS: 0x08,
    DOCUMENT_POSITION_CONTAINED_BY: 0x10,
    DOCUMENT_POSITION_IMPLEMENTATION_SPECIFIC: 0x20
  };

  const node = (object) => bindings.handle(object);
  const wrap = bindings.wrap;
  // A `DOMString?` argument: null and undefined are null.
  const stringOrNull = (value) => value === null || value === undefined ? null : String(value);

  class Node extends bindings.interfaces.EventTarget {
    constructor() { bindings.illegalConstructor(); }

    get nodeType() { return native.nodeType(node(this)); }
    get nodeName() { return native.nodeName(node(this)); }
    // The node document's base URL; `base` elements are not read yet.
    // https://dom.spec.whatwg.org/#dom-node-baseuri
    get baseURI() { return native.nodeBaseURL(node(this)); }
    get ownerDocument() {
      return this.nodeType === 9 ? null : wrap(native.nodeDocument(node(this)));
    }
    get parentNode() { return wrap(native.parent(node(this))); }
    get parentElement() {
      const parent = this.parentNode;
      return parent !== null && parent.nodeType === 1 ? parent : null;
    }
    get childNodes() {
      const parent = node(this);
      return bindings.sameObject(this, "childNodes", () => bindings.treeNodeList(() => native.children(parent)));
    }
    get firstChild() { return wrap(native.firstChild(node(this))); }
    get lastChild() { return wrap(native.lastChild(node(this))); }
    get previousSibling() { return wrap(native.previousSibling(node(this))); }
    get nextSibling() { return wrap(native.nextSibling(node(this))); }
    get isConnected() { return native.isConnected(node(this)); }
    get nodeValue() {
      const type = this.nodeType;
      return type === 3 || type === 4 || type === 7 || type === 8 ? native.data(node(this)) : null;
    }
    set nodeValue(value) {
      const type = this.nodeType;
      if (type === 3 || type === 4 || type === 7 || type === 8) {
        native.setData(node(this), value === null ? "" : String(value));
      }
    }
    get textContent() { return native.textContent(node(this)); }
    set textContent(value) { native.setTextContent(node(this), value === null ? "" : String(value)); }

    hasChildNodes() { return native.firstChild(node(this)) !== null; }
    contains(other) {
      return other === null || other === undefined ? false : native.contains(node(this), node(other));
    }
    getRootNode() {
      let current = this;
      while (current.parentNode !== null) current = current.parentNode;
      return current;
    }
    isSameNode(other) { return this === other; }
    // https://dom.spec.whatwg.org/#dom-node-comparedocumentposition
    compareDocumentPosition(other) {
      return native.compareDocumentPosition(node(this), node(other));
    }
    // https://dom.spec.whatwg.org/#dom-node-isequalnode
    isEqualNode(other) {
      return other === null || other === undefined ? false : native.isEqualNode(node(this), node(other));
    }
    // https://dom.spec.whatwg.org/#dom-node-lookupprefix
    lookupPrefix(namespace) { return native.lookupPrefix(node(this), stringOrNull(namespace)); }
    // https://dom.spec.whatwg.org/#dom-node-lookupnamespaceuri
    lookupNamespaceURI(prefix) { return native.lookupNamespaceURI(node(this), stringOrNull(prefix)); }
    // https://dom.spec.whatwg.org/#dom-node-isdefaultnamespace
    isDefaultNamespace(namespace) {
      return native.isDefaultNamespace(node(this), stringOrNull(namespace));
    }
    cloneNode(subtree = false) {
      const copy = wrap(native.cloneNode(node(this), Boolean(subtree)));
      bindings.nonceCloningSteps(this, copy);
      return copy;
    }
    appendChild(child) { return wrap(native.insertBefore(node(this), node(child), null)); }
    insertBefore(child, reference) {
      return wrap(native.insertBefore(node(this), node(child), bindings.handleOrNull(reference)));
    }
    removeChild(child) { return wrap(native.removeChild(node(this), node(child))); }
    replaceChild(replacement, child) {
      return wrap(native.replaceChild(node(this), node(replacement), node(child)));
    }
  }

  for (const [name, value] of Object.entries({ ...nodeTypes, ...documentPositions })) {
    Object.defineProperty(Node, name, { value, enumerable: true });
    Object.defineProperty(Node.prototype, name, { value, enumerable: true });
  }

  bindings.expose("Node", Node);
})
