// HTMLIFrameElement: an iframe's window and document, and the `src` and `srcdoc` that the
// page loads into the window, when it loads frames.
// https://html.spec.whatwg.org/multipage/iframe-embed-object.html#the-iframe-element
(function (native, bindings) {
  "use strict";

  const node = (object) => bindings.handle(object);

  class HTMLIFrameElement extends bindings.interfaces.HTMLElement {
    constructor() { bindings.illegalConstructor(); }

    // A reflected URL: the attribute resolved against the document's base URL, or as it is
    // when it does not parse.
    // https://html.spec.whatwg.org/multipage/common-dom-interfaces.html#reflecting-content-attributes-in-idl-attributes
    get src() {
      const value = this.getAttribute("src");
      if (value === null) return "";
      return native.parseURL(value, native.documentBaseURL())[0] ?? value;
    }
    set src(value) { this.setAttribute("src", bindings.usvString(value)); }

    get name() { return this.getAttribute("name") ?? ""; }
    set name(value) { this.setAttribute("name", String(value)); }

    get srcdoc() { return this.getAttribute("srcdoc") ?? ""; }
    set srcdoc(value) { this.setAttribute("srcdoc", String(value)); }

    // https://html.spec.whatwg.org/multipage/iframe-embed-object.html#dom-iframe-contentwindow
    get contentWindow() { return native.contentWindow(node(this)); }

    // Every child window's document is same origin with its creator's: an about:blank one in
    // the creator's origin.
    // https://html.spec.whatwg.org/multipage/iframe-embed-object.html#dom-iframe-contentdocument
    get contentDocument() { return native.contentWindow(node(this))?.document ?? null; }
  }
  bindings.expose("HTMLIFrameElement", HTMLIFrameElement);

  // https://html.spec.whatwg.org/multipage/iframe-embed-object.html#iframe-load-event-steps
  bindings.fireFrameLoad = function (handle) {
    bindings.wrap(handle).dispatchEvent(bindings.trusted(new bindings.interfaces.Event("load")));
  };
})
