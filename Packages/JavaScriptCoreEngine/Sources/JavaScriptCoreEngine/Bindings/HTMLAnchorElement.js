// HTMLAnchorElement: an `a` element, with HTMLHyperlinkElementUtils' URL members, its
// reflected attributes, the obsolete ones included, `relList`, and `text`.
// https://html.spec.whatwg.org/multipage/text-level-semantics.html#the-a-element
// https://html.spec.whatwg.org/multipage/obsolete.html#HTMLAnchorElement-partial
(function (native, bindings) {
  "use strict";

  const node = (object) => bindings.handle(object);

  // https://html.spec.whatwg.org/multipage/common-dom-interfaces.html#reflecting-content-attributes-in-idl-attributes
  function reflectString(prototype, property, attribute) {
    Object.defineProperty(prototype, property, {
      get() { return native.getAttribute(node(this), attribute) ?? ""; },
      set(value) { native.setAttribute(node(this), attribute, String(value)); },
      enumerable: true,
      configurable: true
    });
  }

  // https://html.spec.whatwg.org/multipage/urls-and-fetching.html#referrer-policy-attributes
  const policies = [
    "no-referrer", "no-referrer-when-downgrade", "same-origin", "origin", "strict-origin",
    "origin-when-cross-origin", "strict-origin-when-cross-origin", "unsafe-url"
  ];

  class HTMLAnchorElement extends bindings.interfaces.HTMLElement {
    constructor() { bindings.illegalConstructor(); }

    // A USVString reflection.
    get ping() { return native.getAttribute(node(this), "ping") ?? ""; }
    set ping(value) { native.setAttribute(node(this), "ping", bindings.usvString(value)); }

    // An enumerated attribute limited to known values, compared ASCII case-insensitively.
    get referrerPolicy() {
      const value = (native.getAttribute(node(this), "referrerpolicy") ?? "").toLowerCase();
      return policies.includes(value) ? value : "";
    }
    set referrerPolicy(value) { native.setAttribute(node(this), "referrerpolicy", String(value)); }

    // https://html.spec.whatwg.org/multipage/text-level-semantics.html#dom-a-text
    get text() { return native.textContent(node(this)); }
    set text(value) { native.setTextContent(node(this), String(value)); }
  }
  reflectString(HTMLAnchorElement.prototype, "target", "target");
  reflectString(HTMLAnchorElement.prototype, "download", "download");
  reflectString(HTMLAnchorElement.prototype, "rel", "rel");
  // Its supported tokens are the link types it processes, which following it does.
  bindings.defineTokenList(HTMLAnchorElement.prototype, "relList", "rel", ["noopener", "noreferrer", "opener"]);
  reflectString(HTMLAnchorElement.prototype, "hreflang", "hreflang");
  reflectString(HTMLAnchorElement.prototype, "type", "type");
  reflectString(HTMLAnchorElement.prototype, "coords", "coords");
  reflectString(HTMLAnchorElement.prototype, "charset", "charset");
  reflectString(HTMLAnchorElement.prototype, "name", "name");
  reflectString(HTMLAnchorElement.prototype, "rev", "rev");
  reflectString(HTMLAnchorElement.prototype, "shape", "shape");
  bindings.mixin(HTMLAnchorElement, bindings.HTMLHyperlinkElementUtils);
  bindings.expose("HTMLAnchorElement", HTMLAnchorElement);
})
