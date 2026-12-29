// Location and the window's location, reading the document's URL through the page's URL
// parser. The href setter, assign(), and replace() parse their URL against the document's
// base URL, throwing a SyntaxError on failure. A URL that differs from the document's only
// in its fragment navigates to that fragment, as the hash setter does, in any window;
// another navigates an iframe's window through its iframe, and an opened window through its
// opener's page; reload() navigates it to its document's URL. A top-level window cannot
// navigate to another document, so they throw NotSupportedError there, as do the other
// setters. Defined only when the page gives a URL parser.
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
  // to it.
  // https://html.spec.whatwg.org/multipage/nav-history-apis.html#dom-location-href
  function navigate(location, value, replacing) {
    attributes(location);
    const input = bindings.usvString(value);
    const parsed = native.parseURL(input, native.documentBaseURL());
    if (parsed.length === 0) {
      throw bindings.makeDOMException("SyntaxError", `"${input}" is not a valid URL`);
    }
    navigateTo(parsed[0], replacing);
  }

  // A serialized URL's fragment, with its "#", or null when it has none: no other part of
  // a serialization holds a "#".
  function fragment(href) {
    const start = href.indexOf("#");
    return start === -1 ? null : href.slice(start);
  }

  const withoutFragment = (href) => href.slice(0, href.length - (fragment(href) ?? "").length);

  // Navigates the window to `url`: to a fragment of its document without loading, or else
  // through its iframe or its opener's page. A detached window's document is not fully
  // active, so it does nothing.
  // https://html.spec.whatwg.org/multipage/browsing-the-web.html#navigate
  function navigateTo(url, replacing) {
    if (bindings.detached) return;
    const current = native.documentURL();
    if (fragment(url) !== null && withoutFragment(url) === withoutFragment(current)) {
      navigateToFragment(url, replacing || url === current);
    } else if (!native.navigateFrame(url)) {
      cannotNavigate();
    }
  }

  // The document's URL becomes `url` in a new entry, or the current one when `replacing`,
  // with no state; a changed fragment fires hashchange at the window in a task.
  // https://html.spec.whatwg.org/multipage/browsing-the-web.html#navigate-fragid
  function navigateToFragment(url, replacing) {
    const oldURL = native.documentURL();
    bindings.updateURLAndHistory(url, replacing, null);
    if (fragment(oldURL) === fragment(url)) return;
    const fire = () => {
      const event = new bindings.interfaces.HashChangeEvent("hashchange", { oldURL, newURL: url });
      globalThis.dispatchEvent(bindings.trusted(event));
    };
    if (bindings.queueTask === undefined) fire();
    else bindings.queueTask(fire);
  }

  // The hash setter: the document's URL with its fragment set to `value`, navigated to
  // unless the fragment stays the same.
  // https://html.spec.whatwg.org/multipage/nav-history-apis.html#dom-location-hash
  function setHash(location, value) {
    attributes(location);
    const current = native.documentURL();
    const flat = native.setURLAttribute(current, "hash", bindings.usvString(value));
    if (flat.length < 2) return;
    const url = flat[1];
    if (fragment(url) === fragment(current)) return;
    navigateTo(url, false);
  }

  class Location {
    constructor(token = undefined) {
      if (token !== making) throw new TypeError("Illegal constructor");
      locations.add(this);
    }

    assign(url) { navigate(this, url, false); }

    replace(url) { navigate(this, url, true); }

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
    if (name === "href") descriptor.set = function (value) { navigate(this, value, false); };
    else if (name === "hash") descriptor.set = function (value) { setHash(this, value); };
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
