// Element and HTMLElement.
// https://dom.spec.whatwg.org/#interface-element
// https://html.spec.whatwg.org/multipage/dom.html#htmlelement
(function (native, bindings) {
  "use strict";

  const node = (object) => bindings.handle(object);
  const wrap = bindings.wrap;

  class Element extends bindings.interfaces.Node {
    constructor() { bindings.illegalConstructor(); }

    get tagName() { return native.tagName(node(this)); }
    get localName() { return native.localName(node(this)); }
    get namespaceURI() { return native.namespaceURI(node(this)); }
    get prefix() { return native.prefix(node(this)); }
    get id() { return native.getAttribute(node(this), "id") ?? ""; }
    set id(value) { native.setAttribute(node(this), "id", String(value)); }
    get className() { return native.getAttribute(node(this), "class") ?? ""; }
    set className(value) { native.setAttribute(node(this), "class", String(value)); }
    get classList() {
      node(this);
      return bindings.tokenList(this, "class");
    }
    // [PutForwards=value]
    set classList(value) { this.classList.value = value; }

    getAttribute(name) { return native.getAttribute(node(this), String(name)); }
    setAttribute(name, value) { native.setAttribute(node(this), String(name), String(value)); }
    removeAttribute(name) { native.removeAttribute(node(this), String(name)); }
    toggleAttribute(name, force) { return native.toggleAttribute(node(this), String(name), force); }
    hasAttribute(name) { return native.hasAttribute(node(this), String(name)); }
    hasAttributes() { return native.getAttributeNames(node(this)).length > 0; }
    getAttributeNames() { return native.getAttributeNames(node(this)); }

    matches(selectors) { return native.matches(node(this), String(selectors)); }
    webkitMatchesSelector(selectors) { return this.matches(selectors); }
    closest(selectors) { return wrap(native.closest(node(this), String(selectors))); }
    getElementsByTagName(name) {
      return bindings.htmlCollection(native.getElementsByTagName(node(this), String(name)));
    }
    getElementsByClassName(names) {
      return bindings.htmlCollection(native.getElementsByClassName(node(this), String(names)));
    }

    get innerHTML() { return native.innerHTML(node(this)); }
    set innerHTML(value) { native.setInnerHTML(node(this), value === null ? "" : String(value)); }
    get outerHTML() { return native.outerHTML(node(this)); }
  }
  bindings.mixin(Element, bindings.ParentNode);
  bindings.mixin(Element, bindings.ChildNode);
  bindings.mixin(Element, bindings.NonDocumentTypeChildNode);

  class HTMLElement extends Element {
    constructor() { bindings.illegalConstructor(); }

    get title() { return this.getAttribute("title") ?? ""; }
    set title(value) { this.setAttribute("title", value); }
    get lang() { return this.getAttribute("lang") ?? ""; }
    set lang(value) { this.setAttribute("lang", value); }
    get dir() { return this.getAttribute("dir") ?? ""; }
    set dir(value) { this.setAttribute("dir", value); }
    get hidden() { return this.hasAttribute("hidden"); }
    set hidden(value) { this.toggleAttribute("hidden", Boolean(value)); }
    get dataset() { return bindings.dataset(this); }
  }

  bindings.expose("Element", Element);
  bindings.expose("HTMLElement", HTMLElement);
})
