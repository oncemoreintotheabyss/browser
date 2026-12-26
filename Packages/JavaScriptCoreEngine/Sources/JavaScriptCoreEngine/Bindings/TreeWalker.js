// TreeWalker and document.createTreeWalker(), filtering nodes as NodeIterator does
// (`bindings.filterNode`).
// https://dom.spec.whatwg.org/#interface-treewalker
(function (native, bindings) {
  "use strict";

  const accept = 1;
  const reject = 2;
  const making = Symbol("making a TreeWalker");
  const walkers = new WeakMap();
  const filtered = bindings.filterNode;

  function state(walker) {
    const found = walkers.get(walker);
    if (found === undefined) throw new TypeError("Illegal invocation");
    return found;
  }

  const firstOrLast = (node, isFirst) => (isFirst ? node.firstChild : node.lastChild);
  const nextOrPrevious = (node, isNext) => (isNext ? node.nextSibling : node.previousSibling);

  // https://dom.spec.whatwg.org/#concept-traverse-children
  function traverseChildren(walker, isFirst) {
    let node = firstOrLast(walker.current, isFirst);
    while (node !== null) {
      const result = filtered(walker, node);
      if (result === accept) {
        walker.current = node;
        return node;
      }
      const child = result === reject ? null : firstOrLast(node, isFirst);
      if (child !== null) {
        node = child;
        continue;
      }
      node = nextAcrossAncestors(walker, node, isFirst);
    }
    return null;
  }

  // The sibling the children traversal goes on to from `node`, climbing out of the subtrees
  // it entered, or null at the walker's current node.
  function nextAcrossAncestors(walker, start, isFirst) {
    let node = start;
    for (;;) {
      const sibling = nextOrPrevious(node, isFirst);
      if (sibling !== null) return sibling;
      const parent = node.parentNode;
      if (parent === null || parent === walker.root || parent === walker.current) return null;
      node = parent;
    }
  }

  // https://dom.spec.whatwg.org/#concept-traverse-siblings
  function traverseSiblings(walker, isNext) {
    let node = walker.current;
    if (node === walker.root) return null;
    for (;;) {
      let sibling = nextOrPrevious(node, isNext);
      while (sibling !== null) {
        node = sibling;
        const result = filtered(walker, node);
        if (result === accept) {
          walker.current = node;
          return node;
        }
        sibling = firstOrLast(node, isNext);
        if (result === reject || sibling === null) sibling = nextOrPrevious(node, isNext);
      }
      node = node.parentNode;
      if (node === null || node === walker.root) return null;
      if (filtered(walker, node) === accept) return null;
    }
  }

  // https://dom.spec.whatwg.org/#dom-treewalker-previousnode
  function previousNode(walker) {
    let node = walker.current;
    while (node !== walker.root) {
      let sibling = node.previousSibling;
      while (sibling !== null) {
        node = sibling;
        let result = filtered(walker, node);
        while (result !== reject && node.lastChild !== null) {
          node = node.lastChild;
          result = filtered(walker, node);
        }
        if (result === accept) {
          walker.current = node;
          return node;
        }
        sibling = node.previousSibling;
      }
      if (node === walker.root || node.parentNode === null) return null;
      node = node.parentNode;
      if (filtered(walker, node) === accept) {
        walker.current = node;
        return node;
      }
    }
    return null;
  }

  // https://dom.spec.whatwg.org/#dom-treewalker-nextnode
  function nextNode(walker) {
    let node = walker.current;
    let result = accept;
    for (;;) {
      while (result !== reject && node.firstChild !== null) {
        node = node.firstChild;
        result = filtered(walker, node);
        if (result === accept) {
          walker.current = node;
          return node;
        }
      }
      const sibling = followingOutside(walker, node);
      if (sibling === null) return null;
      node = sibling;
      result = filtered(walker, node);
      if (result === accept) {
        walker.current = node;
        return node;
      }
    }
  }

  // The first following node of `start` that is not its descendant, within the root.
  function followingOutside(walker, start) {
    for (let node = start; node !== null && node !== walker.root; node = node.parentNode) {
      if (node.nextSibling !== null) return node.nextSibling;
    }
    return null;
  }

  class TreeWalker {
    constructor(token = undefined, root = undefined, whatToShow = 0, filter = null) {
      if (token !== making) bindings.illegalConstructor();
      walkers.set(this, { root, current: root, whatToShow, filter, isActive: false });
    }

    get root() { return state(this).root; }
    get whatToShow() { return state(this).whatToShow; }
    get filter() { return state(this).filter; }
    get currentNode() { return state(this).current; }
    set currentNode(node) {
      if (!(node instanceof bindings.interfaces.Node)) throw new TypeError("currentNode must be a Node");
      state(this).current = node;
    }

    // https://dom.spec.whatwg.org/#dom-treewalker-parentnode
    parentNode() {
      const walker = state(this);
      let node = walker.current;
      while (node !== null && node !== walker.root) {
        node = node.parentNode;
        if (node !== null && filtered(walker, node) === accept) {
          walker.current = node;
          return node;
        }
      }
      return null;
    }

    firstChild() { return traverseChildren(state(this), true); }
    lastChild() { return traverseChildren(state(this), false); }
    previousSibling() { return traverseSiblings(state(this), false); }
    nextSibling() { return traverseSiblings(state(this), true); }
    previousNode() { return previousNode(state(this)); }
    nextNode() { return nextNode(state(this)); }
  }
  Object.defineProperty(TreeWalker.prototype, Symbol.toStringTag, { value: "TreeWalker", configurable: true });
  bindings.expose("TreeWalker", TreeWalker);

  // https://dom.spec.whatwg.org/#dom-document-createtreewalker
  Object.defineProperty(bindings.interfaces.Document.prototype, "createTreeWalker", {
    value: function createTreeWalker(root, whatToShow = 0xFFFFFFFF, filter = null) {
      if (!(root instanceof bindings.interfaces.Node)) throw new TypeError("createTreeWalker needs a Node");
      return new TreeWalker(making, root, whatToShow >>> 0, filter ?? null);
    },
    writable: true,
    enumerable: true,
    configurable: true,
  });
})
