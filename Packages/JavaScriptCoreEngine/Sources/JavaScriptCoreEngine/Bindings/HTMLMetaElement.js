// HTMLMetaElement: its reflected `name`, `httpEquiv`, `content`, `media`, and obsolete
// `scheme`. What a `meta` element does (a policy, a refresh, a theme color) is the page's,
// which reads its attributes.
// https://html.spec.whatwg.org/multipage/semantics.html#the-meta-element
(function (native, bindings) {
  "use strict";

  class HTMLMetaElement extends bindings.interfaces.HTMLElement {
    constructor() { bindings.illegalConstructor(); }

    get name() { return this.getAttribute("name") ?? ""; }
    set name(value) { this.setAttribute("name", `${value}`); }

    get httpEquiv() { return this.getAttribute("http-equiv") ?? ""; }
    set httpEquiv(value) { this.setAttribute("http-equiv", `${value}`); }

    get content() { return this.getAttribute("content") ?? ""; }
    set content(value) { this.setAttribute("content", `${value}`); }

    get media() { return this.getAttribute("media") ?? ""; }
    set media(value) { this.setAttribute("media", `${value}`); }

    // https://html.spec.whatwg.org/multipage/obsolete.html#dom-meta-scheme
    get scheme() { return this.getAttribute("scheme") ?? ""; }
    set scheme(value) { this.setAttribute("scheme", `${value}`); }
  }

  bindings.expose("HTMLMetaElement", HTMLMetaElement);
})
