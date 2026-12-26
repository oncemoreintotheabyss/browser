// HTMLLinkElement: its reflected `href`, `rel`, `crossOrigin`, `integrity`, `referrerPolicy`,
// `type`, and `disabled`, and the fetch of a stylesheet it links to: when a `link` whose `rel`
// has the `stylesheet` keyword is connected, enabled, and has an `href`, it is fetched through
// the page's Fetch (DOMBindings+StyleSheetLinks.swift) with destination "style", and `load` or
// `error` fires at the element. Nothing applies the sheet to the page's style yet.
// https://html.spec.whatwg.org/multipage/semantics.html#the-link-element
// https://html.spec.whatwg.org/multipage/links.html#link-type-stylesheet
(function (native, bindings) {
  "use strict";

  // https://html.spec.whatwg.org/multipage/urls-and-fetching.html#cors-settings-attributes
  function corsSetting(value) {
    if (value === null) return null;
    return value.toLowerCase() === "use-credentials" ? "use-credentials" : "anonymous";
  }

  // https://html.spec.whatwg.org/multipage/urls-and-fetching.html#referrer-policy-attributes
  const policies = [
    "no-referrer", "no-referrer-when-downgrade", "same-origin", "origin", "strict-origin",
    "origin-when-cross-origin", "strict-origin-when-cross-origin", "unsafe-url"
  ];

  function referrerPolicy(element) {
    const value = (element.getAttribute("referrerpolicy") ?? "").toLowerCase();
    return policies.includes(value) ? value : "";
  }

  // `rel`'s keywords are split on ASCII whitespace and compared ASCII case-insensitively.
  function isStyleSheet(element) {
    const rel = element.getAttribute("rel") ?? "";
    return rel.split(/[\t\n\f\r ]+/).some((keyword) => keyword.toLowerCase() === "stylesheet");
  }

  // A `type` that is present and not empty must name CSS for the sheet to be fetched.
  // https://html.spec.whatwg.org/multipage/links.html#link-type-stylesheet
  function isCSSType(element) {
    const type = element.getAttribute("type");
    if (type === null || type === "") return true;
    return type.split(";")[0].trim().toLowerCase() === "text/css";
  }

  function fire(element, type) {
    element.dispatchEvent(bindings.trusted(new bindings.interfaces.Event(type)));
  }

  // Each element's latest fetch: an answer to one that a later one has overtaken does nothing.
  const fetches = new WeakMap();

  // "Fetch and process the linked resource", for a stylesheet: the request is a potential CORS
  // request with the element's integrity and referrer policy. An empty `href`, or one that does
  // not parse, fetches nothing.
  // https://html.spec.whatwg.org/multipage/semantics.html#fetching-and-processing-a-resource-from-a-link-element
  function obtain(element) {
    const current = {};
    fetches.set(element, current);
    if (!element.isConnected || !isStyleSheet(element) || element.hasAttribute("disabled")) return;
    if (!isCSSType(element)) return;
    const written = element.getAttribute("href");
    if (written === null || written === "") return;
    const url = native.parseURL(written, native.documentBaseURL())[0];
    if (url === undefined) return;
    const setting = corsSetting(element.getAttribute("crossorigin"));
    const fields = [
      url,
      setting === null ? "no-cors" : "cors",
      setting === "anonymous" ? "same-origin" : "include",
      referrerPolicy(element),
      element.getAttribute("integrity") ?? ""
    ];
    native.fetchStyleSheet(fields, (loaded) => {
      if (fetches.get(element) === current) fire(element, loaded ? "load" : "error");
    });
  }

  // The link became connected.
  bindings.linkConnected = function (handle) {
    obtain(bindings.wrap(handle));
  };

  // The attributes whose change fetches the stylesheet again, while the link is connected.
  const fetchingAttributes = ["crossorigin", "disabled", "href", "rel", "type"];

  bindings.linkAttributeChanged = function (handle, qualifiedName) {
    const element = bindings.wrap(handle);
    if (!fetchingAttributes.includes(qualifiedName.toLowerCase())) return;
    if (element.isConnected) obtain(element);
  };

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

    get crossOrigin() { return corsSetting(this.getAttribute("crossorigin")); }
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
  bindings.defineTokenList(HTMLLinkElement.prototype, "relList", "rel");
  reflectString(HTMLLinkElement.prototype, "integrity", "integrity");
  reflectString(HTMLLinkElement.prototype, "type", "type");
  bindings.expose("HTMLLinkElement", HTMLLinkElement);
})
