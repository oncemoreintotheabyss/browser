// AbstractRange, StaticRange, Range, document.createRange(), and Range's
// createContextualFragment(). The boundary points are compared, and a range's string made, by
// the DOM's own algorithms, and its contents are cloned, extracted, deleted, inserted into,
// and surrounded by the DOM's algorithms too, which hand back where the range ends up. A Range
// is not live yet: the mutation algorithms do not update it (the DOM's #2698).
// https://dom.spec.whatwg.org/#interface-abstractrange
// https://dom.spec.whatwg.org/#interface-range
(function (native, bindings) {
  "use strict";

  const making = Symbol("making a range");
  const ranges = new WeakMap();
  const htmlNamespace = "http://www.w3.org/1999/xhtml";
  const handle = (node) => bindings.handle(node);
  const { Node } = bindings.interfaces;

  function state(range) {
    const found = ranges.get(range);
    if (found === undefined) throw new TypeError("Illegal invocation");
    return found;
  }

  function needs(count, args, name) {
    if (args.length < count) throw new TypeError(`${name} needs ${count} arguments`);
  }

  function aNode(value, name) {
    if (!(value instanceof Node)) throw new TypeError(`${name} needs a Node`);
    return value;
  }

  // unsigned long
  const unsignedLong = (value) => Number(value) >>> 0;
  const isDoctype = (node) => node.nodeType === Node.DOCUMENT_TYPE_NODE;
  const root = (node) => node.getRootNode();
  const length = (node) => native.nodeLength(handle(node));
  const index = (node) => native.nodeIndex(handle(node));
  const exception = (name, message) => bindings.makeDOMException(name, message);

  // The position of one boundary point relative to another: "before", "equal", or "after".
  function position(node, offset, other, otherOffset) {
    return native.boundaryPointPosition(handle(node), offset, handle(other), otherOffset);
  }

  // A range's boundary points as the natives take them: start node, start offset, end node,
  // end offset, the nodes as handles.
  function boundaries(found) {
    return [handle(found.startContainer), found.startOffset, handle(found.endContainer), found.endOffset];
  }

  // Sets a range's boundary points to those a native answered, `[startNode, startOffset,
  // endNode, endOffset, node]`, and returns the wrapper of the node it answered with them.
  function update(found, answer) {
    const [startNode, startOffset, endNode, endOffset, node] = answer;
    found.startContainer = bindings.wrap(startNode);
    found.startOffset = startOffset;
    found.endContainer = bindings.wrap(endNode);
    found.endOffset = endOffset;
    return bindings.wrap(node);
  }

  class AbstractRange {
    constructor(token) {
      if (token !== making) bindings.illegalConstructor();
    }

    get startContainer() { return state(this).startContainer; }
    get startOffset() { return state(this).startOffset; }
    get endContainer() { return state(this).endContainer; }
    get endOffset() { return state(this).endOffset; }
    get collapsed() {
      const found = state(this);
      return found.startContainer === found.endContainer && found.startOffset === found.endOffset;
    }
  }

  // https://dom.spec.whatwg.org/#interface-staticrange
  class StaticRange extends AbstractRange {
    constructor(init) {
      needs(1, arguments, "StaticRange");
      super(making);
      const startContainer = aNode(init.startContainer, "StaticRange");
      const startOffset = unsignedLong(init.startOffset);
      const endContainer = aNode(init.endContainer, "StaticRange");
      const endOffset = unsignedLong(init.endOffset);
      if (isDoctype(startContainer) || isDoctype(endContainer)) {
        throw exception("InvalidNodeTypeError", "A range cannot be in a doctype");
      }
      ranges.set(this, { startContainer, startOffset, endContainer, endOffset });
    }
  }

  // Set the start or end: a point after the end, or before the start, or in another tree,
  // collapses the range to it.
  // https://dom.spec.whatwg.org/#concept-range-bp-set
  function setBoundary(range, node, offset, isStart) {
    if (isDoctype(node)) throw exception("InvalidNodeTypeError", "A range cannot be in a doctype");
    if (offset > length(node)) throw exception("IndexSizeError", `${offset} is past the node's end`);
    const found = state(range);
    if (isStart) {
      if (root(found.endContainer) !== root(node) ||
          position(node, offset, found.endContainer, found.endOffset) === "after") {
        found.endContainer = node;
        found.endOffset = offset;
      }
      found.startContainer = node;
      found.startOffset = offset;
    } else {
      if (root(found.startContainer) !== root(node) ||
          position(node, offset, found.startContainer, found.startOffset) === "before") {
        found.startContainer = node;
        found.startOffset = offset;
      }
      found.endContainer = node;
      found.endOffset = offset;
    }
  }

  function parentOf(node) {
    const parent = node.parentNode;
    if (parent === null) throw exception("InvalidNodeTypeError", "The node has no parent");
    return parent;
  }

  function makeRange(document) {
    const range = Object.create(Range.prototype);
    ranges.set(range, { startContainer: document, startOffset: 0, endContainer: document, endOffset: 0 });
    return range;
  }

  // A comparison's answer: -1, 0, or 1 for before, equal, or after.
  const answers = { before: -1, equal: 0, after: 1 };

  class Range extends AbstractRange {
    // https://dom.spec.whatwg.org/#dom-range-range
    constructor() {
      super(making);
      const document = globalThis.document;
      ranges.set(this, { startContainer: document, startOffset: 0, endContainer: document, endOffset: 0 });
    }

    // https://dom.spec.whatwg.org/#dom-range-commonancestorcontainer
    get commonAncestorContainer() {
      const found = state(this);
      let container = found.startContainer;
      while (!container.contains(found.endContainer)) container = container.parentNode;
      return container;
    }

    setStart(node, offset) {
      needs(2, arguments, "setStart");
      setBoundary(this, aNode(node, "setStart"), unsignedLong(offset), true);
    }
    setEnd(node, offset) {
      needs(2, arguments, "setEnd");
      setBoundary(this, aNode(node, "setEnd"), unsignedLong(offset), false);
    }
    setStartBefore(node) {
      const parent = parentOf(aNode(node, "setStartBefore"));
      setBoundary(this, parent, index(node), true);
    }
    setStartAfter(node) {
      const parent = parentOf(aNode(node, "setStartAfter"));
      setBoundary(this, parent, index(node) + 1, true);
    }
    setEndBefore(node) {
      const parent = parentOf(aNode(node, "setEndBefore"));
      setBoundary(this, parent, index(node), false);
    }
    setEndAfter(node) {
      const parent = parentOf(aNode(node, "setEndAfter"));
      setBoundary(this, parent, index(node) + 1, false);
    }

    // https://dom.spec.whatwg.org/#dom-range-collapse
    collapse(toStart = false) {
      const found = state(this);
      if (toStart) {
        found.endContainer = found.startContainer;
        found.endOffset = found.startOffset;
      } else {
        found.startContainer = found.endContainer;
        found.startOffset = found.endOffset;
      }
    }

    // https://dom.spec.whatwg.org/#concept-range-select
    selectNode(node) {
      const parent = parentOf(aNode(node, "selectNode"));
      const offset = index(node);
      Object.assign(state(this), {
        startContainer: parent, startOffset: offset, endContainer: parent, endOffset: offset + 1,
      });
    }
    selectNodeContents(node) {
      aNode(node, "selectNodeContents");
      if (isDoctype(node)) throw exception("InvalidNodeTypeError", "A range cannot be in a doctype");
      Object.assign(state(this), {
        startContainer: node, startOffset: 0, endContainer: node, endOffset: length(node),
      });
    }

    // https://dom.spec.whatwg.org/#dom-range-compareboundarypoints
    compareBoundaryPoints(how, sourceRange) {
      needs(2, arguments, "compareBoundaryPoints");
      const type = Number(how) & 0xFFFF;
      const source = state(sourceRange);
      const found = state(this);
      if (type > 3) throw exception("NotSupportedError", `${type} is not a comparison`);
      if (root(found.startContainer) !== root(source.startContainer)) {
        throw exception("WrongDocumentError", "The ranges are in different trees");
      }
      const thisAtStart = type === 0 || type === 3;
      const sourceAtStart = type === 0 || type === 1;
      const point = thisAtStart ? [found.startContainer, found.startOffset] : [found.endContainer, found.endOffset];
      const other = sourceAtStart
        ? [source.startContainer, source.startOffset] : [source.endContainer, source.endOffset];
      return answers[position(...point, ...other)];
    }

    // https://dom.spec.whatwg.org/#dom-range-comparepoint
    comparePoint(node, offset) {
      needs(2, arguments, "comparePoint");
      const found = state(this);
      const point = checkedPoint(found, aNode(node, "comparePoint"), unsignedLong(offset), true);
      if (position(...point, found.startContainer, found.startOffset) === "before") return -1;
      if (position(...point, found.endContainer, found.endOffset) === "after") return 1;
      return 0;
    }

    // https://dom.spec.whatwg.org/#dom-range-ispointinrange
    isPointInRange(node, offset) {
      needs(2, arguments, "isPointInRange");
      const found = state(this);
      const point = checkedPoint(found, aNode(node, "isPointInRange"), unsignedLong(offset), false);
      if (point === null) return false;
      return position(...point, found.startContainer, found.startOffset) !== "before" &&
        position(...point, found.endContainer, found.endOffset) !== "after";
    }

    // https://dom.spec.whatwg.org/#dom-range-intersectsnode
    intersectsNode(node) {
      const found = state(this);
      if (root(aNode(node, "intersectsNode")) !== root(found.startContainer)) return false;
      const parent = node.parentNode;
      if (parent === null) return true;
      const offset = index(node);
      return position(parent, offset, found.endContainer, found.endOffset) === "before" &&
        position(parent, offset + 1, found.startContainer, found.startOffset) === "after";
    }

    // https://dom.spec.whatwg.org/#concept-range-insert
    insertNode(node) {
      needs(1, arguments, "insertNode");
      aNode(node, "insertNode");
      const found = state(this);
      update(found, native.insertIntoRange(...boundaries(found), handle(node)));
    }

    // https://dom.spec.whatwg.org/#dom-range-clonecontents
    cloneContents() {
      return bindings.wrap(native.cloneRangeContents(...boundaries(state(this))));
    }

    // https://dom.spec.whatwg.org/#dom-range-extractcontents
    extractContents() {
      const found = state(this);
      return update(found, native.extractRangeContents(...boundaries(found)));
    }

    // https://dom.spec.whatwg.org/#dom-range-deletecontents
    deleteContents() {
      const found = state(this);
      update(found, native.deleteRangeContents(...boundaries(found)));
    }

    // https://dom.spec.whatwg.org/#dom-range-surroundcontents
    surroundContents(newParent) {
      needs(1, arguments, "surroundContents");
      aNode(newParent, "surroundContents");
      const found = state(this);
      update(found, native.surroundRangeContents(...boundaries(found), handle(newParent)));
    }

    cloneRange() {
      const found = state(this);
      const range = makeRange(found.startContainer);
      Object.assign(state(range), found);
      return range;
    }

    detach() {}

    // https://dom.spec.whatwg.org/#dom-range-stringifier
    toString() {
      const found = state(this);
      return native.rangeString(
        handle(found.startContainer), found.startOffset, handle(found.endContainer), found.endOffset);
    }

    // https://html.spec.whatwg.org/multipage/dynamic-markup-insertion.html#dom-range-createcontextualfragment
    createContextualFragment(string) {
      needs(1, arguments, "createContextualFragment");
      return bindings.contextualFragment(this, `${string}`, { runScripts: true });
    }
  }

  // The point comparePoint() and isPointInRange() check: a point in another tree is a
  // WrongDocumentError for one and null for the other.
  function checkedPoint(found, node, offset, inOtherTreeThrows) {
    if (root(node) !== root(found.startContainer)) {
      if (!inOtherTreeThrows) return null;
      throw exception("WrongDocumentError", "The point is in another tree");
    }
    if (isDoctype(node)) throw exception("InvalidNodeTypeError", "A range cannot be in a doctype");
    if (offset > length(node)) throw exception("IndexSizeError", `${offset} is past the node's end`);
    return [node, offset];
  }

  // The node document of the range's start, which a Trusted Types check reads.
  bindings.rangeDocument = (range) => {
    const node = state(range).startContainer;
    return node.nodeType === Node.DOCUMENT_NODE ? node : node.ownerDocument;
  };

  // createContextualFragment()'s steps after its markup is known: parsed in the context of
  // the start's element, or a new body element, with the options given, its scripts left to
  // run once inserted unless they say otherwise.
  // https://html.spec.whatwg.org/multipage/dynamic-markup-insertion.html#dom-range-createcontextualfragment
  bindings.contextualFragment = (range, markup, options) => {
    const node = state(range).startContainer;
    const document = bindings.rangeDocument(range);
    let element = null;
    if (node.nodeType === Node.ELEMENT_NODE) element = node;
    else if (node.nodeType !== Node.DOCUMENT_NODE && node.nodeType !== Node.DOCUMENT_FRAGMENT_NODE) {
      element = node.parentElement;
    }
    const isHTMLRoot = element !== null && element.localName === "html" &&
      element.namespaceURI === htmlNamespace && document.contentType === "text/html";
    if (element === null || isHTMLRoot) element = document.createElementNS(htmlNamespace, "body");
    return bindings.parseHTMLForInsertion(element, markup, options);
  };

  const comparisons = { START_TO_START: 0, START_TO_END: 1, END_TO_END: 2, END_TO_START: 3 };
  for (const [name, value] of Object.entries(comparisons)) {
    Object.defineProperty(Range, name, { value, enumerable: true });
    Object.defineProperty(Range.prototype, name, { value, enumerable: true });
  }
  for (const constructor of [AbstractRange, StaticRange, Range]) {
    Object.defineProperty(constructor.prototype, Symbol.toStringTag, { value: constructor.name, configurable: true });
  }

  // https://dom.spec.whatwg.org/#dom-document-createrange
  Object.defineProperty(bindings.interfaces.Document.prototype, "createRange", {
    value: function createRange() { return makeRange(this); },
    writable: true, enumerable: true, configurable: true,
  });

  bindings.expose("AbstractRange", AbstractRange);
  bindings.expose("StaticRange", StaticRange);
  bindings.expose("Range", Range);
})
