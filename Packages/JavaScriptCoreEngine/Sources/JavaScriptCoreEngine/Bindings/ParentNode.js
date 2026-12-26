// The ParentNode mixin: Document, DocumentFragment, and Element.
// https://dom.spec.whatwg.org/#interface-parentnode
(function (native, bindings) {
  "use strict";

  const node = (object) => bindings.handle(object);
  const wrap = bindings.wrap;

  // Nodes and strings as the native functions take them: handles and strings.
  bindings.nodesOrStrings = (values) =>
    values.map((value) => (typeof value === "object" && value !== null ? node(value) : String(value)));

  const elementChildren = (object) =>
    native.children(node(object)).filter((handle) => native.nodeType(handle) === 1);

  class ParentNode {
    get children() {
      return bindings.sameObject(this, "children", () => bindings.treeHTMLCollection(() => elementChildren(this)));
    }
    get firstElementChild() { return wrap(elementChildren(this)[0]); }
    get lastElementChild() { return wrap(elementChildren(this).at(-1)); }
    get childElementCount() { return elementChildren(this).length; }

    append(...nodes) { native.append(node(this), bindings.nodesOrStrings(nodes)); }
    prepend(...nodes) { native.prepend(node(this), bindings.nodesOrStrings(nodes)); }
    replaceChildren(...nodes) {
      while (this.firstChild !== null) this.removeChild(this.firstChild);
      this.append(...nodes);
    }
    querySelector(selectors) { return wrap(native.querySelector(node(this), String(selectors))); }
    querySelectorAll(selectors) {
      return bindings.nodeList(native.querySelectorAll(node(this), String(selectors)));
    }
  }

  bindings.ParentNode = ParentNode;
})
