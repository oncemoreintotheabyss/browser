// NodeList and HTMLCollection, as snapshots of the nodes they held when made.
// https://dom.spec.whatwg.org/#interface-nodelist
// https://dom.spec.whatwg.org/#interface-htmlcollection
(function (native, bindings) {
  "use strict";

  const contents = new WeakMap();
  const items = (list) => {
    const nodes = contents.get(list);
    if (nodes === undefined) throw new TypeError("Illegal invocation");
    return nodes;
  };

  function fill(list, handles) {
    const nodes = handles.map(bindings.wrap);
    contents.set(list, nodes);
    nodes.forEach((node, index) => {
      Object.defineProperty(list, index, { value: node, enumerable: true });
    });
    return list;
  }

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
    namedItem(name) {
      if (name === "") return null;
      return items(this).find((element) =>
        element.id === name || element.getAttribute("name") === name) ?? null;
    }
    [Symbol.iterator]() { return items(this).values(); }
  }

  bindings.nodeList = (handles) => fill(Object.create(NodeList.prototype), handles);
  bindings.htmlCollection = (handles) => fill(Object.create(HTMLCollection.prototype), handles);
  bindings.expose("NodeList", NodeList);
  bindings.expose("HTMLCollection", HTMLCollection);
})
