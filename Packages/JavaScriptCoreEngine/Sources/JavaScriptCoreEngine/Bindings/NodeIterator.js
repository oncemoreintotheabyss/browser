// NodeFilter, NodeIterator, and document.createNodeIterator(). An iterator is not adjusted
// when a node it points at is removed (the "NodeIterator pre-removing steps").
// https://dom.spec.whatwg.org/#interface-nodefilter
// https://dom.spec.whatwg.org/#interface-nodeiterator
(function (native, bindings) {
  "use strict";

  const accept = 1;
  const making = Symbol("making a NodeIterator");
  const iterators = new WeakMap();

  function state(iterator) {
    const found = iterators.get(iterator);
    if (found === undefined) throw new TypeError("Illegal invocation");
    return found;
  }

  // https://dom.spec.whatwg.org/#concept-node-filter
  function filtered(iterator, node) {
    if (iterator.isActive) throw bindings.makeDOMException("InvalidStateError", "The filter is running");
    if ((iterator.whatToShow & (1 << (node.nodeType - 1))) === 0) return 3;
    if (iterator.filter === null) return accept;
    iterator.isActive = true;
    try {
      const filter = iterator.filter;
      const result = typeof filter === "function"
        ? Reflect.apply(filter, undefined, [node]) : filter.acceptNode(node);
      return Number(result) & 0xFFFF;
    } finally {
      iterator.isActive = false;
    }
  }
  // For TreeWalker, whose state has the same members.
  bindings.filterNode = filtered;

  function following(node, root) {
    if (node.firstChild !== null) return node.firstChild;
    for (let current = node; current !== null && current !== root; current = current.parentNode) {
      if (current.nextSibling !== null) return current.nextSibling;
    }
    return null;
  }

  function preceding(node, root) {
    if (node === root) return null;
    let current = node.previousSibling;
    if (current === null) return node.parentNode;
    while (current.lastChild !== null) current = current.lastChild;
    return current;
  }

  // https://dom.spec.whatwg.org/#concept-nodeiterator-traverse
  function traverse(object, isNext) {
    const iterator = state(object);
    let node = iterator.referenceNode;
    let isBefore = iterator.isPointerBeforeReferenceNode;
    for (;;) {
      if (isNext && !isBefore) node = following(node, iterator.root);
      else if (!isNext && isBefore) node = preceding(node, iterator.root);
      if (node === null) return null;
      isBefore = !isNext;
      if (filtered(iterator, node) === accept) break;
    }
    iterator.referenceNode = node;
    iterator.isPointerBeforeReferenceNode = isBefore;
    return node;
  }

  class NodeIterator {
    constructor(token = undefined, root = undefined, whatToShow = 0, filter = null) {
      if (token !== making) bindings.illegalConstructor();
      iterators.set(this, {
        root, referenceNode: root, isPointerBeforeReferenceNode: true, whatToShow, filter, isActive: false
      });
    }

    get root() { return state(this).root; }

    get referenceNode() { return state(this).referenceNode; }

    get pointerBeforeReferenceNode() { return state(this).isPointerBeforeReferenceNode; }

    get whatToShow() { return state(this).whatToShow; }

    get filter() { return state(this).filter; }

    nextNode() { return traverse(this, true); }

    previousNode() { return traverse(this, false); }

    detach() { state(this); }
  }
  Object.defineProperty(NodeIterator.prototype, Symbol.toStringTag, { value: "NodeIterator", configurable: true });
  bindings.expose("NodeIterator", NodeIterator);

  // A callback interface with constants: an interface object that is not a constructor.
  const NodeFilter = {};
  const constants = {
    FILTER_ACCEPT: 1, FILTER_REJECT: 2, FILTER_SKIP: 3,
    SHOW_ALL: 0xFFFFFFFF, SHOW_ELEMENT: 0x1, SHOW_ATTRIBUTE: 0x2, SHOW_TEXT: 0x4, SHOW_CDATA_SECTION: 0x8,
    SHOW_ENTITY_REFERENCE: 0x10, SHOW_ENTITY: 0x20, SHOW_PROCESSING_INSTRUCTION: 0x40, SHOW_COMMENT: 0x80,
    SHOW_DOCUMENT: 0x100, SHOW_DOCUMENT_TYPE: 0x200, SHOW_DOCUMENT_FRAGMENT: 0x400, SHOW_NOTATION: 0x800
  };
  for (const [name, value] of Object.entries(constants)) {
    Object.defineProperty(NodeFilter, name, { value, enumerable: true });
  }
  Object.defineProperty(globalThis, "NodeFilter", { value: NodeFilter, writable: true, configurable: true });

  // https://dom.spec.whatwg.org/#dom-document-createnodeiterator
  Object.defineProperty(bindings.interfaces.Document.prototype, "createNodeIterator", {
    value: function createNodeIterator(root, whatToShow = 0xFFFFFFFF, filter = null) {
      if (!(root instanceof bindings.interfaces.Node)) throw new TypeError("createNodeIterator needs a Node");
      return new NodeIterator(making, root, whatToShow >>> 0, filter ?? null);
    },
    writable: true,
    enumerable: true,
    configurable: true
  });
})
