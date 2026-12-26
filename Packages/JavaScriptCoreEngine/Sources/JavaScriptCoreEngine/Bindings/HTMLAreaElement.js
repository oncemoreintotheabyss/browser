// HTMLAreaElement: an `area` element, with HTMLHyperlinkElementUtils' URL members, its
// reflected attributes, the obsolete `noHref` included, and `relList`.
// https://html.spec.whatwg.org/multipage/image-maps.html#the-area-element
// https://html.spec.whatwg.org/multipage/obsolete.html#HTMLAreaElement-partial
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

  class HTMLAreaElement extends bindings.interfaces.HTMLElement {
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

    // A boolean reflection.
    get noHref() { return native.getAttribute(node(this), "nohref") !== null; }
    set noHref(value) {
      if (value) native.setAttribute(node(this), "nohref", "");
      else native.removeAttribute(node(this), "nohref");
    }
  }
  reflectString(HTMLAreaElement.prototype, "alt", "alt");
  reflectString(HTMLAreaElement.prototype, "coords", "coords");
  reflectString(HTMLAreaElement.prototype, "shape", "shape");
  reflectString(HTMLAreaElement.prototype, "target", "target");
  reflectString(HTMLAreaElement.prototype, "download", "download");
  reflectString(HTMLAreaElement.prototype, "rel", "rel");
  // Its supported tokens are the link types it processes, which following it does.
  bindings.defineTokenList(HTMLAreaElement.prototype, "relList", "rel", ["noopener", "noreferrer", "opener"]);
  bindings.mixin(HTMLAreaElement, bindings.HTMLHyperlinkElementUtils);
  bindings.expose("HTMLAreaElement", HTMLAreaElement);
})
