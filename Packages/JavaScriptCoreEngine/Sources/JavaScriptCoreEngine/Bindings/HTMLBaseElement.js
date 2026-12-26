// HTMLBaseElement: its `href`, which a script sets to change the document base URL, and its
// `target`. Which `base` element counts, and the frozen base URL, are the page's
// (`DocumentBaseURLs`).
// https://html.spec.whatwg.org/multipage/semantics.html#the-base-element
(function (native, bindings) {
  "use strict";

  class HTMLBaseElement extends bindings.interfaces.HTMLElement {
    constructor() { bindings.illegalConstructor(); }

    // The attribute, or the empty string, parsed against the document's fallback base URL
    // (its URL), not its base URL, which this element may set; as it is when it does not parse.
    // https://html.spec.whatwg.org/multipage/semantics.html#dom-base-href
    get href() {
      const value = this.getAttribute("href") ?? "";
      return native.parseURL(value, this.ownerDocument.URL)[0] ?? value;
    }
    set href(value) { this.setAttribute("href", `${value}`); }

    get target() { return this.getAttribute("target") ?? ""; }
    set target(value) { this.setAttribute("target", `${value}`); }
  }

  bindings.expose("HTMLBaseElement", HTMLBaseElement);
})
