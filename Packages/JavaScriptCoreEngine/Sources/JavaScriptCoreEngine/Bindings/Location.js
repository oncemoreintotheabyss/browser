// Location and the window's location, reading the document's URL through the page's URL
// parser. The href setter, assign(), and replace() parse their URL against the document's
// base URL, throwing a SyntaxError on failure, and navigate an iframe's window through its
// iframe, and an opened window through its opener's page; reload() navigates it to its
// document's URL. A top-level window cannot navigate, so they throw NotSupportedError there,
// as do the other setters. Defined only when the page gives a URL parser.
// https://html.spec.whatwg.org/multipage/nav-history-apis.html#the-location-interface
(function (native, bindings) {
  "use strict";

  if (!native.hasURLParsing()) return;

  const making = Symbol("making a Location");
  const locations = new WeakSet();
  const attributeNames = ["href", "origin", "protocol", "host", "hostname", "port", "pathname", "search", "hash"];

  // The document's URL, its attributes by name.
  function attributes(location) {
    if (!locations.has(location)) throw new TypeError("Illegal invocation");
    const flat = native.parseURLRecord(native.documentURL());
    const found = {};
    for (let index = 0; index + 1 < flat.length; index += 2) found[flat[index]] = flat[index + 1];
    return found;
  }

  function cannotNavigate() {
    throw bindings.makeDOMException("NotSupportedError", "This document cannot navigate");
  }

  // The steps the href setter, assign(), and replace() share: parse the URL, then navigate
  // to it. A detached window's document is not fully active, so it does nothing.
  // https://html.spec.whatwg.org/multipage/nav-history-apis.html#dom-location-href
  function navigate(location, value) {
    attributes(location);
    const input = bindings.usvString(value);
    const parsed = native.parseURL(input, native.documentBaseURL());
    if (parsed.length === 0) {
      throw bindings.makeDOMException("SyntaxError", `"${input}" is not a valid URL`);
    }
    if (bindings.detached) return;
    if (!native.navigateFrame(parsed[0])) cannotNavigate();
  }

  class Location {
    constructor(token = undefined) {
      if (token !== making) throw new TypeError("Illegal constructor");
      locations.add(this);
    }

    assign(url) { navigate(this, url); }

    replace(url) { navigate(this, url); }

    // Reloads the document by navigating its iframe or opened window to the document's URL
    // again, which fetches it afresh; a detached window's document does nothing.
    // https://html.spec.whatwg.org/multipage/nav-history-apis.html#dom-location-reload
    reload() {
      attributes(this);
      if (bindings.detached) return;
      if (!native.navigateFrame(native.documentURL())) cannotNavigate();
    }

    toString() { return attributes(this).href ?? ""; }
  }
  for (const name of attributeNames) {
    const descriptor = {
      get() { return attributes(this)[name] ?? ""; },
      enumerable: true,
      configurable: true
    };
    if (name === "href") descriptor.set = function (value) { navigate(this, value); };
    else if (name !== "origin") descriptor.set = function (value) { attributes(this); cannotNavigate(value); };
    Object.defineProperty(Location.prototype, name, descriptor);
  }
  Object.defineProperty(Location.prototype, Symbol.toStringTag, { value: "Location", configurable: true });
  bindings.expose("Location", Location);

  // [PutForwards=href, LegacyUnforgeable] readonly attribute Location location.
  const location = new Location(making);
  Object.defineProperty(globalThis, "location", {
    get() { return location; },
    set(value) { location.href = value; },
    enumerable: true,
    configurable: false
  });

  // Document's location: the window's Location for the window's own document, null for any
  // other document (one DOMParser or createHTMLDocument made).
  // https://html.spec.whatwg.org/multipage/nav-history-apis.html#dom-document-location
  Object.defineProperty(bindings.interfaces.Document.prototype, "location", {
    get() { return this === globalThis.document ? location : null; },
    set(value) { if (this === globalThis.document) location.href = value; },
    enumerable: true,
    configurable: true
  });
})
