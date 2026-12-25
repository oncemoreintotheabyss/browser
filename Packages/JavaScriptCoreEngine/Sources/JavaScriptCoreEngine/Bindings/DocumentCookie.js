// Document's cookie: the page's cookies for the document's URL, as a cookie string. A
// cookie-averse document, one without a browsing context (not the window's document) or
// whose URL is not HTTP(S), reads "" and ignores writes.
// https://html.spec.whatwg.org/multipage/dom.html#dom-document-cookie
(function (native, bindings) {
  "use strict";

  const { Document } = bindings.interfaces;

  // https://html.spec.whatwg.org/multipage/dom.html#cookie-averse-document-object
  function cookieURL(document) {
    if (!(document instanceof Document)) throw new TypeError("Illegal invocation");
    if (document !== globalThis.document) return null;
    const url = native.nodeURL(bindings.handle(document));
    return /^https?:/.test(url) ? url : null;
  }

  Object.defineProperty(Document.prototype, "cookie", {
    get() {
      const url = cookieURL(this);
      return url === null ? "" : native.documentCookie(url);
    },
    set(value) {
      const url = cookieURL(this);
      const cookieString = bindings.usvString(value);
      if (url !== null) native.setDocumentCookie(url, cookieString);
    },
    enumerable: true,
    configurable: true
  });
})
