// HTMLImageElement: its reflected attributes, and "update the image data", which fetches the
// image its `src`, its `srcset`, or its `picture`'s `source` names through the page's Fetch
// (DOMBindings+Images.swift) and fires `load` or `error` at it. Nothing decodes the image: an
// answer that is not a network error loads, and the element has no size.
// https://html.spec.whatwg.org/multipage/embedded-content.html#the-img-element
(function (native, bindings) {
  "use strict";

  const htmlNamespace = "http://www.w3.org/1999/xhtml";
  const whitespace = /[\t\n\f\r ]/;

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

  function isHTML(node, localName) {
    return node !== null && node.nodeType === 1 && node.localName === localName &&
      node.namespaceURI === htmlNamespace;
  }

  // The URL of a source set's first image candidate, or null when it has none: its
  // descriptors are skipped, since every candidate is taken as one of the same density.
  // https://html.spec.whatwg.org/multipage/images.html#parse-a-srcset-attribute
  function firstCandidate(srcset) {
    let position = 0;
    while (position < srcset.length) {
      while (position < srcset.length &&
        (whitespace.test(srcset[position]) || srcset[position] === ",")) position += 1;
      let end = position;
      while (end < srcset.length && !whitespace.test(srcset[end])) end += 1;
      let url = srcset.slice(position, end);
      if (url.endsWith(",")) url = url.replace(/,+$/, "");
      if (url !== "") return url;
      position = end;
    }
    return null;
  }

  // The URL the element's image comes from, as written: the first `source` before it in its
  // `picture` with a candidate, then its own `srcset`, then its `src`. A `source`'s `media`
  // and `type` are not checked.
  // https://html.spec.whatwg.org/multipage/images.html#select-an-image-source
  function selectedSource(image) {
    const parent = image.parentNode;
    if (isHTML(image, "img") && isHTML(parent, "picture")) {
      for (const child of parent.childNodes) {
        if (child === image) break;
        if (!isHTML(child, "source")) continue;
        const url = firstCandidate(child.getAttribute("srcset") ?? "");
        if (url !== null) return url;
      }
    }
    const url = isHTML(image, "img") ? firstCandidate(image.getAttribute("srcset") ?? "") : null;
    if (url !== null) return url;
    const src = image.getAttribute("src");
    return src === null || src === "" ? null : src;
  }

  function fire(image, type) {
    image.dispatchEvent(bindings.trusted(new bindings.interfaces.Event(type)));
  }

  // Each image's latest update: an update that a later one has overtaken does nothing more.
  const updates = new WeakMap();

  // "Update the image data", after a stable state, approximated by a microtask: the request
  // its CORS settings and referrer policy describe, then `load` or `error`.
  // https://html.spec.whatwg.org/multipage/images.html#update-the-image-data
  function updateImageData(image) {
    const update = {};
    updates.set(image, update);
    queueMicrotask(() => {
      if (updates.get(image) !== update) return;
      const written = selectedSource(image);
      if (written === null) return;
      const url = native.parseURL(written, native.documentBaseURL())[0];
      const setting = corsSetting(image.getAttribute("crossorigin"));
      const fields = [
        url ?? "",
        setting === null ? "no-cors" : "cors",
        setting === "anonymous" ? "same-origin" : "include",
        image.referrerPolicy ?? ""
      ];
      const started = url !== undefined && native.fetchImage(fields, (loaded) => {
        if (updates.get(image) === update) fire(image, loaded ? "load" : "error");
      });
      if (url === undefined) fire(image, "error");
      else if (!started) updates.delete(image);
    });
  }

  const imageAttributes = ["crossorigin", "referrerpolicy", "sizes", "src", "srcset"];
  const sourceAttributes = ["media", "sizes", "srcset", "type"];

  // The relevant mutations that are an attribute set, changed, or removed: one of an image's
  // own, or of a `source` in a `picture`, for each image after it.
  // https://html.spec.whatwg.org/multipage/images.html#relevant-mutations
  bindings.imageAttributeChanged = function (handle, qualifiedName) {
    const element = bindings.wrap(handle);
    // An HTML element's attribute names are lowercased as they are set.
    const name = qualifiedName.toLowerCase();
    if (isHTML(element, "img")) {
      if (imageAttributes.includes(name)) updateImageData(element);
      return;
    }
    // An image button loads its `src` as an image does, while its type is Image Button.
    // https://html.spec.whatwg.org/multipage/input.html#image-button-state-(type=image)
    if (isHTML(element, "input")) {
      const isImageButton = (element.getAttribute("type") ?? "").toLowerCase() === "image";
      if (isImageButton && (name === "src" || name === "type")) updateImageData(element);
      return;
    }
    const parent = element.parentNode;
    if (!isHTML(element, "source") || !isHTML(parent, "picture")) return;
    if (!sourceAttributes.includes(name)) return;
    for (let sibling = element.nextSibling; sibling !== null; sibling = sibling.nextSibling) {
      if (isHTML(sibling, "img")) updateImageData(sibling);
    }
  };

  class HTMLImageElement extends bindings.interfaces.HTMLElement {
    constructor() { bindings.illegalConstructor(); }

    // https://html.spec.whatwg.org/multipage/common-dom-interfaces.html#reflecting-content-attributes-in-idl-attributes
    get src() {
      const value = this.getAttribute("src");
      if (value === null) return "";
      return native.parseURL(value, native.documentBaseURL())[0] ?? value;
    }
    set src(value) { this.setAttribute("src", bindings.usvString(value)); }

    get srcset() { return this.getAttribute("srcset") ?? ""; }
    set srcset(value) { this.setAttribute("srcset", bindings.usvString(value)); }

    get alt() { return this.getAttribute("alt") ?? ""; }
    set alt(value) { this.setAttribute("alt", String(value)); }

    get crossOrigin() { return corsSetting(this.getAttribute("crossorigin")); }
    set crossOrigin(value) {
      if (value === null) this.removeAttribute("crossorigin");
      else this.setAttribute("crossorigin", String(value));
    }

    get referrerPolicy() {
      const value = (this.getAttribute("referrerpolicy") ?? "").toLowerCase();
      return policies.includes(value) ? value : "";
    }
    set referrerPolicy(value) { this.setAttribute("referrerpolicy", String(value)); }
  }
  bindings.expose("HTMLImageElement", HTMLImageElement);

  // The legacy factory function `new Image(width, height)`: an `img` element of the window's
  // document, with the `width` and `height` given.
  // https://html.spec.whatwg.org/multipage/embedded-content.html#dom-image
  function Image(width, height) {
    if (new.target === undefined) throw new TypeError("Image must be called with new");
    const image = globalThis.document.createElement("img");
    if (width !== undefined) image.setAttribute("width", String(width >>> 0));
    if (height !== undefined) image.setAttribute("height", String(height >>> 0));
    return image;
  }
  Object.defineProperty(Image, "prototype", { value: HTMLImageElement.prototype });
  Object.defineProperty(globalThis, "Image", {
    value: Image, writable: true, enumerable: false, configurable: true
  });
})
