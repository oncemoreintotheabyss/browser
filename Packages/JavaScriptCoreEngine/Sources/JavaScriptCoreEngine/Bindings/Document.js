// Document, DocumentType, and DocumentFragment.
// https://dom.spec.whatwg.org/#interface-document
// https://html.spec.whatwg.org/multipage/dom.html#the-document-object
(function (native, bindings) {
  "use strict";

  const node = (object) => bindings.handle(object);
  const wrap = bindings.wrap;
  const htmlNamespace = "http://www.w3.org/1999/xhtml";
  const svgNamespace = "http://www.w3.org/2000/svg";

  // The first child of `parent` that is an HTML element named `localName`.
  function htmlChild(parent, localName) {
    if (parent === null) return null;
    for (let child = parent.firstChild; child !== null; child = child.nextSibling) {
      if (child.nodeType === 1 && child.namespaceURI === htmlNamespace && child.localName === localName) {
        return child;
      }
    }
    return null;
  }

  // The document's HTML elements, in tree order, that `test` accepts, as a live
  // HTMLCollection, the same one for each `key`.
  function htmlElements(document, key, test) {
    const handle = node(document);
    return bindings.sameObject(document, key, () => bindings.treeHTMLCollection(() =>
      native.getElementsByTagName(handle, "*").filter((element) =>
        native.namespaceURI(element) === htmlNamespace && test(element))));
  }

  // How to serialize each document, from any realm: only its own realm reaches its tree.
  const serializers = bindings.sharedWeakMap("documentSerializers");
  bindings.noteDocument = function (document, handle) {
    serializers.set(document, () => native.innerHTML(handle));
  };

  // Whether `object` is a document of any realm, and its markup.
  bindings.isDocument = (object) => serializers.has(object);
  bindings.documentMarkup = (document) => serializers.get(document)();

  class Document extends bindings.interfaces.Node {
    // A new empty XML document of type application/xml; its origin is left unset, as a
    // DOMImplementation document's is (#2929).
    // https://dom.spec.whatwg.org/#dom-document-document
    constructor() {
      const handle = native.createEmptyDocument(false, "application/xml");
      const document = bindings.makeWrapper(new.target.prototype, handle);
      bindings.noteDocument(document, handle);
      return document;
    }

    get documentElement() { return this.firstElementChild; }
    get head() { return htmlChild(this.documentElement, "head"); }
    get body() {
      const root = this.documentElement;
      return htmlChild(root, "body") ?? htmlChild(root, "frameset");
    }
    get title() {
      const title = this.getElementsByTagName("title")[0];
      return title === undefined ? "" : title.textContent.replace(/[\t\n\f\r ]+/g, " ").trim();
    }
    // The window, for the window's document; a document with no browsing context has none.
    // https://html.spec.whatwg.org/multipage/nav-history-apis.html#dom-document-defaultview
    get defaultView() { return this === globalThis.document ? globalThis : null; }
    // https://dom.spec.whatwg.org/#dom-document-url
    get URL() { return native.nodeURL(node(this)); }
    get documentURI() { return native.nodeURL(node(this)); }
    // https://dom.spec.whatwg.org/#dom-document-characterset
    get characterSet() { return native.encodingName(node(this)); }
    get charset() { return native.encodingName(node(this)); }
    get inputEncoding() { return native.encodingName(node(this)); }
    // https://dom.spec.whatwg.org/#dom-document-contenttype
    get contentType() { return native.contentType(node(this)); }
    // The first child that is a doctype.
    // https://dom.spec.whatwg.org/#dom-document-doctype
    get doctype() {
      for (let child = this.firstChild; child !== null; child = child.nextSibling) {
        if (child.nodeType === 10) return child;
      }
      return null;
    }
    // The window's document's referrer, as the page gave it; another document has none.
    // https://html.spec.whatwg.org/multipage/dom.html#dom-document-referrer
    get referrer() { return this === globalThis.document ? native.documentReferrer() : ""; }
    // The `script` element whose classic script is running, when it is in this document.
    // https://html.spec.whatwg.org/multipage/dom.html#dom-document-currentscript
    get currentScript() { return wrap(native.currentScript(node(this))); }
    get compatMode() { return native.isQuirksMode(node(this)) ? "BackCompat" : "CSS1Compat"; }
    // The current document readiness: the window's document's, as the page sets it, and the
    // initial "complete" for a document no page loads.
    // https://html.spec.whatwg.org/multipage/dom.html#dom-document-readystate
    get readyState() { return this === globalThis.document ? native.documentReadiness() : "complete"; }
    // The origin's effective domain, serialized, or "" for an opaque origin.
    // https://html.spec.whatwg.org/multipage/browsers.html#dom-document-domain
    get domain() { return native.effectiveDomain(node(this)); }
    // A document with no browsing context, or an opaque origin, throws; otherwise nothing
    // changes, as in an origin-keyed agent cluster, which every agent cluster here is.
    // The registrable domain suffix check, which needs the public suffix list, is not made.
    set domain(value) {
      String(value);
      if (this !== globalThis.document || native.effectiveDomain(node(this)) === "") {
        throw bindings.makeDOMException("SecurityError", "This document cannot set its domain");
      }
    }
    // https://html.spec.whatwg.org/multipage/dom.html#dom-document-images
    get images() { return htmlElements(this, "images", (handle) => native.localName(handle) === "img"); }
    // https://html.spec.whatwg.org/multipage/dom.html#dom-document-forms
    get forms() { return htmlElements(this, "forms", (handle) => native.localName(handle) === "form"); }
    // The `a` and `area` elements with an `href`.
    // https://html.spec.whatwg.org/multipage/dom.html#dom-document-links
    get links() {
      return htmlElements(this, "links", (handle) => ["a", "area"].includes(native.localName(handle)) &&
        native.getAttribute(handle, "href") !== null);
    }

    getElementById(id) { return wrap(native.getElementById(node(this), String(id))); }
    getElementsByTagName(name) { return bindings.elementsByTagName(this, name); }
    getElementsByClassName(names) { return bindings.elementsByClassName(this, names); }
    // https://html.spec.whatwg.org/multipage/dom.html#dom-document-getelementsbyname
    getElementsByName(elementName) {
      if (arguments.length < 1) throw new TypeError("getElementsByName needs 1 argument");
      const name = String(elementName);
      const document = node(this);
      return bindings.treeNodeList(() => native.getElementsByTagName(document, "*").filter((handle) =>
        native.namespaceURI(handle) === "http://www.w3.org/1999/xhtml" && native.getAttribute(handle, "name") === name));
    }
    createElement(localName) { return wrap(native.createElement(node(this), String(localName))); }
    createElementNS(namespace, qualifiedName) {
      const namespaceOrNull = namespace === null || namespace === undefined ? null : String(namespace);
      return wrap(native.createElementNS(node(this), namespaceOrNull, String(qualifiedName)));
    }
    createTextNode(data) { return wrap(native.createTextNode(node(this), String(data))); }
    createComment(data) { return wrap(native.createComment(node(this), String(data))); }
    createDocumentFragment() { return wrap(native.createDocumentFragment(node(this))); }
    // https://dom.spec.whatwg.org/#dom-document-createprocessinginstruction
    createProcessingInstruction(target, data) {
      if (arguments.length < 2) throw new TypeError("createProcessingInstruction needs 2 arguments");
      return wrap(native.createProcessingInstruction(node(this), String(target), String(data)));
    }
    // https://dom.spec.whatwg.org/#dom-document-createcdatasection
    createCDATASection(data) {
      if (arguments.length < 1) throw new TypeError("createCDATASection needs 1 argument");
      return wrap(native.createCDATASection(node(this), String(data)));
    }
    // https://dom.spec.whatwg.org/#dom-document-importnode
    importNode(importedNode, subtree = false) {
      return wrap(native.importNode(node(this), node(importedNode), Boolean(subtree)));
    }
    // https://dom.spec.whatwg.org/#dom-document-adoptnode
    adoptNode(adoptedNode) {
      return wrap(native.adoptNode(node(this), node(adoptedNode)));
    }
    getElementsByTagNameNS(namespace, localName) {
      return bindings.elementsByTagNameNS(this, namespace, localName);
    }
    // The root element when it is an SVG `svg` element.
    // https://svgwg.org/svg2-draft/struct.html#__svg__Document__rootElement
    get rootElement() {
      const root = this.documentElement;
      return root !== null && root.namespaceURI === svgNamespace && root.localName === "svg" ? root : null;
    }
  }
  bindings.mixin(Document, bindings.ParentNode);

  class DocumentType extends bindings.interfaces.Node {
    constructor() { bindings.illegalConstructor(); }

    get name() { return native.nodeName(node(this)); }
    get publicId() { return native.publicID(node(this)); }
    get systemId() { return native.systemID(node(this)); }
  }
  bindings.mixin(DocumentType, bindings.ChildNode);

  class DocumentFragment extends bindings.interfaces.Node {
    // A new fragment in the window's document.
    // https://dom.spec.whatwg.org/#dom-documentfragment-documentfragment
    constructor() {
      const handle = native.createDocumentFragment(native.document());
      return bindings.makeWrapper(new.target.prototype, handle);
    }

    getElementById(id) { return wrap(native.getElementById(node(this), String(id))); }
  }
  bindings.mixin(DocumentFragment, bindings.ParentNode);

  bindings.expose("Document", Document);
  bindings.expose("DocumentType", DocumentType);
  bindings.expose("DocumentFragment", DocumentFragment);
})
