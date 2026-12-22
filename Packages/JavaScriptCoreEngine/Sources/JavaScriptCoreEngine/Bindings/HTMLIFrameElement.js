// HTMLIFrameElement: an iframe's window and document. Only the initial about:blank document
// is modelled: `src` and `srcdoc` load nothing.
// https://html.spec.whatwg.org/multipage/iframe-embed-object.html#the-iframe-element
(function (native, bindings) {
  "use strict";

  const node = (object) => bindings.handle(object);

  class HTMLIFrameElement extends bindings.interfaces.HTMLElement {
    constructor() { bindings.illegalConstructor(); }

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
