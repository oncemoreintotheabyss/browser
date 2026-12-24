// DOMImplementation: `document.implementation`, which makes doctypes and new documents. A new
// document's origin is left unset, as a DOMParser document's is.
// https://dom.spec.whatwg.org/#interface-domimplementation
(function (native, bindings) {
  "use strict";

  const node = (object) => bindings.handle(object);
  const wrap = bindings.wrap;
  const documents = new WeakMap();
  const htmlNamespace = "http://www.w3.org/1999/xhtml";
  const svgNamespace = "http://www.w3.org/2000/svg";

  function needs(count, name, args) {
    if (args.length < count) throw new TypeError(`${name} needs ${count} arguments`);
  }

  // https://dom.spec.whatwg.org/#dom-document-createdocument (the content type)
  function xmlContentType(namespace) {
    if (namespace === htmlNamespace) return "application/xhtml+xml";
    if (namespace === svgNamespace) return "image/svg+xml";
    return "application/xml";
  }

  class DOMImplementation {
    constructor() { bindings.illegalConstructor(); }

    // https://dom.spec.whatwg.org/#dom-domimplementation-createdocumenttype
    createDocumentType(name, publicId, systemId) {
      needs(3, "createDocumentType", arguments);
      return wrap(native.createDocumentType(
        node(documentOf(this)), String(name), String(publicId), String(systemId)));
    }

    // https://dom.spec.whatwg.org/#dom-domimplementation-createdocument
    createDocument(namespace, qualifiedName, doctype = null) {
      needs(2, "createDocument", arguments);
      const namespaceOrNull = namespace === null || namespace === undefined ? null : String(namespace);
      const name = qualifiedName === null ? "" : String(qualifiedName);
      if (doctype !== null && !(doctype instanceof bindings.interfaces.DocumentType)) {
        throw new TypeError("createDocument's doctype must be a DocumentType or null");
      }
      const document = wrap(native.createEmptyDocument(false, xmlContentType(namespaceOrNull)));
      const element = name === "" ? null : document.createElementNS(namespaceOrNull, name);
      if (doctype !== null) document.appendChild(doctype);
      if (element !== null) document.appendChild(element);
      return document;
    }

    // https://dom.spec.whatwg.org/#dom-domimplementation-createhtmldocument
    createHTMLDocument(title) {
      const document = wrap(native.createEmptyDocument(true, "text/html"));
      document.appendChild(wrap(native.createDocumentType(node(document), "html", "", "")));
      const html = document.appendChild(document.createElement("html"));
      const head = html.appendChild(document.createElement("head"));
      if (title !== undefined) {
        const titleElement = head.appendChild(document.createElement("title"));
        titleElement.appendChild(document.createTextNode(String(title)));
      }
      html.appendChild(document.createElement("body"));
      return document;
    }

    // https://dom.spec.whatwg.org/#dom-domimplementation-hasfeature
    hasFeature() { return true; }
  }

  function documentOf(implementation) {
    const document = documents.get(implementation);
    if (document === undefined) throw new TypeError("Illegal invocation");
    return document;
  }

  // The document's DOMImplementation, the same object each time.
  // https://dom.spec.whatwg.org/#dom-document-implementation
  const implementations = new WeakMap();
  Object.defineProperty(bindings.interfaces.Document.prototype, "implementation", {
    get() {
      if (!(this instanceof bindings.interfaces.Document)) throw new TypeError("Illegal invocation");
      let implementation = implementations.get(this);
      if (implementation === undefined) {
        implementation = Object.create(DOMImplementation.prototype);
        documents.set(implementation, this);
        implementations.set(this, implementation);
      }
      return implementation;
    },
    enumerable: true,
    configurable: true,
  });

  bindings.expose("DOMImplementation", DOMImplementation);
})
