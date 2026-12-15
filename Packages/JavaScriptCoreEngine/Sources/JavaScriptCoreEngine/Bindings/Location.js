// Location and the window's location, reading the document's URL through the page's URL
// parser. Navigating is not here: the setters, assign(), replace(), and reload() throw.
// Defined only when the page gives a URL parser.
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

  class Location {
    constructor(token = undefined) {
      if (token !== making) throw new TypeError("Illegal constructor");
      locations.add(this);
    }

    assign(url) { attributes(this); cannotNavigate(url); }

    replace(url) { attributes(this); cannotNavigate(url); }

    reload() { attributes(this); cannotNavigate(); }

    toString() { return attributes(this).href ?? ""; }
  }
  for (const name of attributeNames) {
    const descriptor = {
      get() { return attributes(this)[name] ?? ""; },
      enumerable: true,
      configurable: true
    };
    if (name !== "origin") descriptor.set = function (value) { attributes(this); cannotNavigate(value); };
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
})
