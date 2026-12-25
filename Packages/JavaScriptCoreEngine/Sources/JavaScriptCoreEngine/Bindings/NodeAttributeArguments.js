// Node's methods given an Attr, which is a Node but not one of the tree's: comparing positions
// and equality, `contains()`, and the HierarchyRequestError and NotFoundError that inserting,
// replacing, or removing one throws. Wraps Node.js's methods, which take only the tree's nodes.
// https://dom.spec.whatwg.org/#interface-node
(function (native, bindings) {
  "use strict";

  const Node = bindings.interfaces.Node;
  const attributeHandle = bindings.attributeHandle;
  const isAttr = (value) => attributeHandle(value) !== undefined;

  const PRECEDING = Node.DOCUMENT_POSITION_PRECEDING;
  const FOLLOWING = Node.DOCUMENT_POSITION_FOLLOWING;
  const CONTAINS = Node.DOCUMENT_POSITION_CONTAINS;
  const CONTAINED_BY = Node.DOCUMENT_POSITION_CONTAINED_BY;
  const DISCONNECTED = Node.DOCUMENT_POSITION_DISCONNECTED;
  const IMPLEMENTATION_SPECIFIC = Node.DOCUMENT_POSITION_IMPLEMENTATION_SPECIFIC;

  const original = {
    appendChild: Node.prototype.appendChild,
    compareDocumentPosition: Node.prototype.compareDocumentPosition,
    contains: Node.prototype.contains,
    insertBefore: Node.prototype.insertBefore,
    isEqualNode: Node.prototype.isEqualNode,
    removeChild: Node.prototype.removeChild,
    replaceChild: Node.prototype.replaceChild,
  };

  // A `Node` argument: the tree's node or an Attr, and a TypeError for anything else.
  function requireNode(value) {
    if (!isAttr(value)) bindings.handle(value);
    return value;
  }

  // A consistent order for an Attr with no element and a node outside its tree: nodes before
  // Attrs, each in the order their handles were made.
  function orderKey(value) {
    const handle = attributeHandle(value);
    return handle === undefined ? 2 * bindings.handle(value) : 2 * handle + 1;
  }

  // https://dom.spec.whatwg.org/#dom-node-comparedocumentposition
  function comparePositions(self, other) {
    if (self === other) return 0;
    let node1 = other;
    let node2 = self;
    let attr1 = null;
    let attr2 = null;
    if (isAttr(node1)) {
      attr1 = node1;
      node1 = attr1.ownerElement;
    }
    if (isAttr(node2)) {
      attr2 = node2;
      node2 = attr2.ownerElement;
      if (attr1 !== null && node1 !== null && node2 === node1) {
        for (const attr of node2.attributes) {
          if (attr === attr1) return IMPLEMENTATION_SPECIFIC | PRECEDING;
          if (attr === attr2) return IMPLEMENTATION_SPECIFIC | FOLLOWING;
        }
      }
    }
    if (node1 === null || node2 === null) {
      const order = orderKey(other) < orderKey(self) ? PRECEDING : FOLLOWING;
      return DISCONNECTED | IMPLEMENTATION_SPECIFIC | order;
    }
    if (node1 === node2) return attr2 !== null ? CONTAINS | PRECEDING : CONTAINED_BY | FOLLOWING;
    // An ancestor's Attr precedes the node without containing it, and the other way about.
    let position = original.compareDocumentPosition.call(node2, node1);
    if (attr1 !== null) position &= ~CONTAINS;
    if (attr2 !== null) position &= ~CONTAINED_BY;
    return position;
  }

  const hierarchyRequestError = () =>
    bindings.makeDOMException("HierarchyRequestError", "An Attr cannot be in the tree");
  const notFoundError = () => bindings.makeDOMException("NotFoundError", "The child is not a child of this node");

  // Pre-insert's and replace's checks, in their order, when any of the three is an Attr.
  // https://dom.spec.whatwg.org/#concept-node-ensure-pre-insertion-validity
  function checkAttributeArguments(parent, node, child) {
    if (!isAttr(parent) && !isAttr(node) && !isAttr(child)) return;
    const type = isAttr(parent) ? 2 : parent.nodeType;
    if (type !== 1 && type !== 9 && type !== 11) throw hierarchyRequestError();
    if (!isAttr(node) && node.contains(parent)) throw hierarchyRequestError();
    if (child !== null && child.parentNode !== parent) throw notFoundError();
    throw hierarchyRequestError();
  }

  const members = {
    compareDocumentPosition(other) {
      requireNode(this);
      requireNode(other);
      if (!isAttr(this) && !isAttr(other)) return original.compareDocumentPosition.call(this, other);
      return comparePositions(this, other);
    },
    isEqualNode(other) {
      if (isAttr(other)) return false;
      return original.isEqualNode.call(this, other);
    },
    contains(other) {
      if (isAttr(other)) return false;
      return original.contains.call(this, other);
    },
    appendChild(node) {
      checkAttributeArguments(requireNode(this), requireNode(node), null);
      return original.appendChild.call(this, node);
    },
    insertBefore(node, child) {
      const reference = child === undefined || child === null ? null : requireNode(child);
      checkAttributeArguments(requireNode(this), requireNode(node), reference);
      return original.insertBefore.call(this, node, child);
    },
    removeChild(child) {
      if (isAttr(requireNode(child)) || isAttr(requireNode(this))) throw notFoundError();
      return original.removeChild.call(this, child);
    },
    replaceChild(node, child) {
      checkAttributeArguments(requireNode(this), requireNode(node), requireNode(child));
      return original.replaceChild.call(this, node, child);
    },
  };
  for (const [name, value] of Object.entries(members)) {
    const descriptor = Object.getOwnPropertyDescriptor(Node.prototype, name);
    Object.defineProperty(Node.prototype, name, { ...descriptor, value });
  }
})
