// URL, its URL parsed and its attributes set by the page's URL parser, which also gives every
// attribute's value, and its searchParams a URLSearchParams that updates it (see
// URLSearchParams.js). Defined only when the page gives a URL parser and form encodings.
// https://url.spec.whatwg.org/#url-class
(function (native, bindings) {
  "use strict";

  if (!native.hasURLParsing() || !native.hasFormEncoding()) return;

  // Each URL's record (its attributes, by name) and its query object.
  const urls = new WeakMap();

  function state(url) {
    const found = urls.get(url);
    if (found === undefined) throw new TypeError("Illegal invocation");
    return found;
  }

  // The flat list of names and values a native function answers, as an object; null when it
  // answers nothing.
  function record(flat) {
    if (flat.length === 0) return null;
    const attributes = {};
    for (let index = 0; index < flat.length; index += 2) attributes[flat[index]] = flat[index + 1];
    return attributes;
  }

  // The API URL parser: a base that does not parse is a failure.
  // https://url.spec.whatwg.org/#api-url-parser
  function parse(url, base) {
    let baseHref;
    if (base !== undefined) {
      const parsedBase = record(native.parseURLRecord(bindings.usvString(base)));
      if (parsedBase === null) return null;
      baseHref = parsedBase.href;
    }
    return record(native.parseURLRecord(bindings.usvString(url), baseHref));
  }

  const query = (attributes) => attributes.search.slice(1);

  // https://url.spec.whatwg.org/#url-initialize
  function initialize(url, attributes) {
    const urlState = { attributes, queryObject: null };
    // The update steps set the query to the list's serialization, as the search setter does
    // without parsing the list again.
    urlState.queryObject = bindings.makeURLQueryObject(query(attributes), (serialized) => {
      setAttribute(urlState, "search", serialized);
    });
    urls.set(url, urlState);
  }

  function setAttribute(urlState, name, value) {
    const changed = native.setURLAttribute(urlState.attributes.href, name, bindings.usvString(value));
    urlState.attributes = record(changed) ?? urlState.attributes;
  }

  function needs(count, given, method) {
    if (given < count) throw new TypeError(`${method} needs ${count} argument`);
  }

  class URL {
    constructor(url, base = undefined) {
      needs(1, arguments.length, "URL");
      const attributes = parse(url, base);
      if (attributes === null) throw new TypeError(`Invalid URL: ${bindings.usvString(url)}`);
      initialize(this, attributes);
    }

    static parse(url, base = undefined) {
      needs(1, arguments.length, "URL.parse");
      const attributes = parse(url, base);
      if (attributes === null) return null;
      const parsed = Object.create(URL.prototype);
      initialize(parsed, attributes);
      return parsed;
    }

    static canParse(url, base = undefined) {
      needs(1, arguments.length, "URL.canParse");
      return parse(url, base) !== null;
    }

    get href() { return state(this).attributes.href; }
    set href(value) {
      const urlState = state(this);
      const attributes = record(native.parseURLRecord(bindings.usvString(value)));
      if (attributes === null) throw new TypeError(`Invalid URL: ${bindings.usvString(value)}`);
      urlState.attributes = attributes;
      bindings.resetURLQueryObject(urlState.queryObject, query(attributes));
    }

    get origin() { return state(this).attributes.origin; }

    get protocol() { return state(this).attributes.protocol; }
    set protocol(value) { setAttribute(state(this), "protocol", value); }

    get username() { return state(this).attributes.username; }
    set username(value) { setAttribute(state(this), "username", value); }

    get password() { return state(this).attributes.password; }
    set password(value) { setAttribute(state(this), "password", value); }

    get host() { return state(this).attributes.host; }
    set host(value) { setAttribute(state(this), "host", value); }

    get hostname() { return state(this).attributes.hostname; }
    set hostname(value) { setAttribute(state(this), "hostname", value); }

    get port() { return state(this).attributes.port; }
    set port(value) { setAttribute(state(this), "port", value); }

    get pathname() { return state(this).attributes.pathname; }
    set pathname(value) { setAttribute(state(this), "pathname", value); }

    get search() { return state(this).attributes.search; }
    set search(value) {
      const urlState = state(this);
      setAttribute(urlState, "search", value);
      bindings.resetURLQueryObject(urlState.queryObject, query(urlState.attributes));
    }

    get searchParams() { return state(this).queryObject; }

    get hash() { return state(this).attributes.hash; }
    set hash(value) { setAttribute(state(this), "hash", value); }

    toJSON() { return state(this).attributes.href; }

    toString() { return state(this).attributes.href; }
  }
  Object.defineProperty(URL.prototype, Symbol.toStringTag, { value: "URL", configurable: true });

  bindings.expose("URL", URL);
  bindings.expose("webkitURL", URL);
})
