// Element and HTMLElement.
// https://dom.spec.whatwg.org/#interface-element
// https://html.spec.whatwg.org/multipage/dom.html#htmlelement
(function (native, bindings) {
  "use strict";

  const node = (object) => bindings.handle(object);
  const wrap = bindings.wrap;

  function needs(count, name, args) {
    if (args.length < count) throw new TypeError(`${name} needs ${count} arguments`);
  }

  // A namespace argument: null, undefined, and the empty string are null.
  function namespaceOrNull(namespace) {
    if (namespace === null || namespace === undefined) return null;
    const string = String(namespace);
    return string === "" ? null : string;
  }

  // An element's client area as far as it is known without layout, or null.
  const clientSize = (element) =>
    bindings.viewportClientSize?.(element) ?? bindings.renderedSize?.(element) ?? null;

  // The descendants of `root` with `localName` in `namespace`, either "*" for any, for
  // Document's and Element's getElementsByTagNameNS().
  // https://dom.spec.whatwg.org/#concept-getelementsbytagnamens
  bindings.elementsByTagNameNS = function (root, namespace, localName) {
    const handle = node(root);
    const namespaceName = namespaceOrNull(namespace);
    const name = String(localName);
    return bindings.treeHTMLCollection(() => native.getElementsByTagNameNS(handle, namespaceName, name));
  };

  // https://dom.spec.whatwg.org/#concept-getelementsbytagname
  bindings.elementsByTagName = function (root, qualifiedName) {
    const handle = node(root);
    const name = String(qualifiedName);
    return bindings.treeHTMLCollection(() => native.getElementsByTagName(handle, name));
  };

  // https://dom.spec.whatwg.org/#concept-getelementsbyclassname
  bindings.elementsByClassName = function (root, classNames) {
    const handle = node(root);
    const names = String(classNames);
    return bindings.treeHTMLCollection(() => native.getElementsByClassName(handle, names));
  };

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

    getAttribute(name) { return native.getAttribute(node(this), String(name)); }
    setAttribute(name, value) { native.setAttribute(node(this), String(name), String(value)); }
    removeAttribute(name) { native.removeAttribute(node(this), String(name)); }
    toggleAttribute(name, force) { return native.toggleAttribute(node(this), String(name), force); }
    hasAttribute(name) { return native.hasAttribute(node(this), String(name)); }
    hasAttributes() { return native.getAttributeNames(node(this)).length > 0; }
    getAttributeNames() { return native.getAttributeNames(node(this)); }
    // An empty namespace is null.
    // https://dom.spec.whatwg.org/#dom-element-getattributens
    getAttributeNS(namespace, localName) {
      needs(2, "getAttributeNS", arguments);
      return native.getAttributeNS(node(this), namespaceOrNull(namespace), String(localName));
    }
    setAttributeNS(namespace, qualifiedName, value) {
      needs(3, "setAttributeNS", arguments);
      native.setAttributeNS(node(this), namespaceOrNull(namespace), String(qualifiedName), String(value));
    }
    removeAttributeNS(namespace, localName) {
      needs(2, "removeAttributeNS", arguments);
      native.removeAttributeNS(node(this), namespaceOrNull(namespace), String(localName));
    }
    hasAttributeNS(namespace, localName) {
      needs(2, "hasAttributeNS", arguments);
      return native.hasAttributeNS(node(this), namespaceOrNull(namespace), String(localName));
    }

    matches(selectors) { return native.matches(node(this), String(selectors)); }
    webkitMatchesSelector(selectors) { return this.matches(selectors); }
    closest(selectors) { return wrap(native.closest(node(this), String(selectors))); }
    getElementsByTagName(name) { return bindings.elementsByTagName(this, name); }
    getElementsByTagNameNS(namespace, localName) {
      return bindings.elementsByTagNameNS(this, namespace, localName);
    }
    getElementsByClassName(names) { return bindings.elementsByClassName(this, names); }

    get innerHTML() { return native.innerHTML(node(this)); }
    set innerHTML(value) { native.setInnerHTML(node(this), value === null ? "" : String(value)); }
    get outerHTML() { return native.outerHTML(node(this)); }
    // https://html.spec.whatwg.org/multipage/dynamic-markup-insertion.html#dom-element-outerhtml
    set outerHTML(value) {
      const markup = value === null ? "" : String(value);
      bindings.replaceWithMarkup(this, (context) => adjacentFragment(context, markup));
    }

    // With no layout, no element has a box, so its client area is 0 by 0, except the one that
    // stands for the viewport, whose size the window gives (`bindings.viewportClientSize`), and
    // an `img`, whose rendered size the image bindings give (`bindings.renderedSize`).
    // https://drafts.csswg.org/cssom-view/#dom-element-clientwidth
    get clientWidth() { return clientSize(this)?.width ?? 0; }
    get clientHeight() { return clientSize(this)?.height ?? 0; }

    // https://html.spec.whatwg.org/multipage/dynamic-markup-insertion.html#dom-element-insertadjacenthtml
    insertAdjacentHTML(position, string) {
      if (arguments.length < 2) throw new TypeError("insertAdjacentHTML needs 2 arguments");
      const where = String(position).replace(/[A-Z]/g, (letter) => letter.toLowerCase());
      const markup = String(string);
      const parent = this.parentNode;
      let context;
      if (where === "beforebegin" || where === "afterend") {
        context = parent;
        if (context === null || context.nodeType === 9) {
          throw bindings.makeDOMException("NoModificationAllowedError", "The element has no parent element");
        }
      } else if (where === "afterbegin" || where === "beforeend") {
        context = this;
      } else {
        throw bindings.makeDOMException("SyntaxError", `"${where}" is not a position`);
      }
      const fragment = adjacentFragment(context, markup);
      if (where === "beforebegin") parent.insertBefore(fragment, this);
      else if (where === "afterbegin") this.insertBefore(fragment, this.firstChild);
      else if (where === "beforeend") this.appendChild(fragment);
      else parent.insertBefore(fragment, this.nextSibling);
    }

    // https://dom.spec.whatwg.org/#dom-element-insertadjacentelement
    insertAdjacentElement(where, element) {
      if (arguments.length < 2) throw new TypeError("insertAdjacentElement needs 2 arguments");
      if (!(element instanceof Element)) throw new TypeError("insertAdjacentElement needs an Element");
      return bindings.wrap(
        native.insertAdjacentElement(bindings.handle(this), String(where), bindings.handle(element)));
    }

    // https://dom.spec.whatwg.org/#dom-element-insertadjacenttext
    insertAdjacentText(where, data) {
      if (arguments.length < 2) throw new TypeError("insertAdjacentText needs 2 arguments");
      native.insertAdjacentText(bindings.handle(this), String(where), String(data));
    }
  }

  // The fragment `markup` parses to in the context of `context`, as the fragment parsing
  // algorithm gives it: parsed into a shallow copy of the context, so the context itself does
  // not change.
  function adjacentFragment(context, markup) {
    const document = context.ownerDocument;
    const isHTMLRoot = context.localName === "html" && context.namespaceURI === "http://www.w3.org/1999/xhtml";
    const copy = context.nodeType !== 1 || isHTMLRoot ? document.createElement("body") : context.cloneNode(false);
    copy.innerHTML = markup;
    const fragment = document.createDocumentFragment();
    while (copy.firstChild !== null) fragment.appendChild(copy.firstChild);
    return fragment;
  }

  // The outerHTML setter's steps after its markup is known: `element` replaced by the
  // fragment `parse(context)` gives, the context being its parent, or a new body element when
  // that is a fragment. With no parent it does nothing, and a document parent throws.
  // https://html.spec.whatwg.org/multipage/dynamic-markup-insertion.html#dom-element-outerhtml
  bindings.replaceWithMarkup = function (element, parse) {
    const parent = element.parentNode;
    if (parent === null) return;
    if (parent.nodeType === 9) {
      throw bindings.makeDOMException("NoModificationAllowedError", "The element's parent is a document");
    }
    const context = parent.nodeType === 11
      ? element.ownerDocument.createElementNS("http://www.w3.org/1999/xhtml", "body")
      : parent;
    parent.replaceChild(parse(context), element);
  };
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

    // With no layout the bindings are a non-CSS user agent, whose getters give the descendant
    // text content.
    // https://html.spec.whatwg.org/multipage/dom.html#dom-innertext
    get innerText() { return this.textContent; }
    set innerText(value) {
      const fragment = renderedTextFragment(value === null ? "" : String(value), this.ownerDocument);
      this.replaceChildren(fragment);
    }
    get outerText() { return this.textContent; }
    // https://html.spec.whatwg.org/multipage/dom.html#the-outertext-idl-attribute
    set outerText(value) {
      const parent = this.parentNode;
      if (parent === null) throw bindings.makeDOMException("NoModificationAllowedError", "The element has no parent");
      const next = this.nextSibling;
      const previous = this.previousSibling;
      const fragment = renderedTextFragment(value === null ? "" : String(value), this.ownerDocument);
      if (fragment.firstChild === null) fragment.appendChild(this.ownerDocument.createTextNode(""));
      parent.replaceChild(fragment, this);
      if (next !== null && next.previousSibling?.nodeType === 3) mergeWithNextText(next.previousSibling);
      if (previous?.nodeType === 3) mergeWithNextText(previous);
    }

    // Activation.js
    click() { bindings.click(node(this)); }
  }

  // The rendered text fragment: the text's runs between line breaks as Text nodes, each line
  // break (CR, LF, or CR LF) a br element.
  // https://html.spec.whatwg.org/multipage/dom.html#rendered-text-fragment
  function renderedTextFragment(input, document) {
    const fragment = document.createDocumentFragment();
    for (const [index, line] of input.split(/\r\n|\r|\n/).entries()) {
      if (index > 0) fragment.appendChild(document.createElementNS("http://www.w3.org/1999/xhtml", "br"));
      if (line !== "") fragment.appendChild(document.createTextNode(line));
    }
    return fragment;
  }

  // Merge with the next text node.
  // https://html.spec.whatwg.org/multipage/dom.html#merge-with-the-next-text-node
  function mergeWithNextText(node) {
    const next = node.nextSibling;
    if (next === null || next.nodeType !== 3) return;
    node.appendData(next.data);
    next.remove();
  }

  bindings.defineTokenList(Element.prototype, "classList", "class");
  bindings.expose("Element", Element);
  bindings.expose("HTMLElement", HTMLElement);
})
