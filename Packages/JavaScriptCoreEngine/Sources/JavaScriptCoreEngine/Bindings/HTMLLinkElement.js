// HTMLLinkElement: its reflected `href`, `rel`, `as`, `crossOrigin`, `integrity`,
// `referrerPolicy`, `type`, and `disabled`. What the element fetches is in LinkedResources.js.
// https://html.spec.whatwg.org/multipage/semantics.html#the-link-element
(function (native, bindings) {
  "use strict";

  const { corsSetting, referrerPolicy } = bindings.linkAttributes;

  // The preload and module preload destinations.
  const destinations = [
    "audioworklet", "fetch", "font", "image", "json", "paintworklet", "script",
    "serviceworker", "sharedworker", "style", "text", "track", "worker"
  ];

  function reflectString(prototype, property, attribute) {
    Object.defineProperty(prototype, property, {
      get() { return this.getAttribute(attribute) ?? ""; },
      set(value) { this.setAttribute(attribute, String(value)); },
      enumerable: true,
      configurable: true
    });
  }

  class HTMLLinkElement extends bindings.interfaces.HTMLElement {
    constructor() { bindings.illegalConstructor(); }

    // https://html.spec.whatwg.org/multipage/common-dom-interfaces.html#reflecting-content-attributes-in-idl-attributes
    get href() {
      const value = this.getAttribute("href");
      if (value === null) return "";
      return native.parseURL(value, native.documentBaseURL())[0] ?? value;
    }
    set href(value) { this.setAttribute("href", bindings.usvString(value)); }

    // Limited to only known values, so an unknown one reads as the empty string.
    // https://html.spec.whatwg.org/multipage/semantics.html#attr-link-as
    get as() {
      const value = (this.getAttribute("as") ?? "").toLowerCase();
      return destinations.includes(value) ? value : "";
    }
    set as(value) { this.setAttribute("as", String(value)); }

    get crossOrigin() { return corsSetting(this); }
    set crossOrigin(value) {
      if (value === null) this.removeAttribute("crossorigin");
      else this.setAttribute("crossorigin", String(value));
    }

    get referrerPolicy() { return referrerPolicy(this); }
    set referrerPolicy(value) { this.setAttribute("referrerpolicy", String(value)); }

    get disabled() { return this.hasAttribute("disabled"); }
    set disabled(value) {
      if (value) this.setAttribute("disabled", "");
      else this.removeAttribute("disabled");
    }
  }
  reflectString(HTMLLinkElement.prototype, "rel", "rel");
  const supportedTypes = bindings.resourceLinkTypes.map(({ keyword }) => keyword);
  bindings.defineTokenList(HTMLLinkElement.prototype, "relList", "rel", supportedTypes);
  reflectString(HTMLLinkElement.prototype, "integrity", "integrity");
  reflectString(HTMLLinkElement.prototype, "type", "type");
  bindings.expose("HTMLLinkElement", HTMLLinkElement);
})
