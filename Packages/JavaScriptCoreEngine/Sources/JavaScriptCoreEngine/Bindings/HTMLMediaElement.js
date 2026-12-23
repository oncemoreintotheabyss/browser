// HTMLMediaElement, HTMLVideoElement, and HTMLAudioElement: their reflected `src` and
// `crossOrigin`, and the media element load algorithm as far as fetching: setting `src`
// fetches it through the page's Fetch (DOMBindings+Media.swift) with destination "video" or
// "audio". Nothing plays media yet, so every resource then fails as not supported, and `error`
// fires at the element.
// https://html.spec.whatwg.org/multipage/media.html#media-elements
(function (native, bindings) {
  "use strict";

  // https://html.spec.whatwg.org/multipage/urls-and-fetching.html#cors-settings-attributes
  function corsSetting(value) {
    if (value === null) return null;
    return value.toLowerCase() === "use-credentials" ? "use-credentials" : "anonymous";
  }

  function fireError(element) {
    element.dispatchEvent(bindings.trusted(new bindings.interfaces.Event("error")));
  }

  // Each element's latest load: a load that a later one has overtaken does nothing more.
  const loads = new WeakMap();

  // The media element load algorithm, then the resource selection algorithm's steps for a
  // `src` attribute, after a stable state, approximated by a microtask; every failure ends in
  // the dedicated media source failure steps, which fire `error`.
  // https://html.spec.whatwg.org/multipage/media.html#media-element-load-algorithm
  // https://html.spec.whatwg.org/multipage/media.html#concept-media-load-algorithm
  function load(element) {
    const current = {};
    loads.set(element, current);
    queueMicrotask(() => {
      if (loads.get(element) !== current) return;
      const written = element.getAttribute("src");
      if (written === null) return;
      const url = written === "" ? undefined : native.parseURL(written, native.documentBaseURL())[0];
      const setting = corsSetting(element.getAttribute("crossorigin"));
      const fields = [
        url ?? "",
        setting === null ? "no-cors" : "cors",
        setting === "anonymous" ? "same-origin" : "include",
        ""
      ];
      const started = url !== undefined && native.fetchMedia(fields, element.localName, () => {
        if (loads.get(element) === current) fireError(element);
      });
      if (!started && url === undefined) fireError(element);
    });
  }

  // Setting or changing `src` loads; removing it does not.
  // https://html.spec.whatwg.org/multipage/media.html#attr-media-src
  bindings.mediaAttributeChanged = function (handle, qualifiedName) {
    const element = bindings.wrap(handle);
    if (qualifiedName.toLowerCase() === "src" && element.hasAttribute("src")) load(element);
  };

  class HTMLMediaElement extends bindings.interfaces.HTMLElement {
    constructor() { bindings.illegalConstructor(); }

    // https://html.spec.whatwg.org/multipage/common-dom-interfaces.html#reflecting-content-attributes-in-idl-attributes
    get src() {
      const value = this.getAttribute("src");
      if (value === null) return "";
      return native.parseURL(value, native.documentBaseURL())[0] ?? value;
    }
    set src(value) { this.setAttribute("src", bindings.usvString(value)); }

    get crossOrigin() { return corsSetting(this.getAttribute("crossorigin")); }
    set crossOrigin(value) {
      if (value === null) this.removeAttribute("crossorigin");
      else this.setAttribute("crossorigin", String(value));
    }
  }
  bindings.expose("HTMLMediaElement", HTMLMediaElement);

  class HTMLVideoElement extends HTMLMediaElement {
    constructor() { bindings.illegalConstructor(); }
  }
  bindings.expose("HTMLVideoElement", HTMLVideoElement);

  class HTMLAudioElement extends HTMLMediaElement {
    constructor() { bindings.illegalConstructor(); }
  }
  bindings.expose("HTMLAudioElement", HTMLAudioElement);
})
