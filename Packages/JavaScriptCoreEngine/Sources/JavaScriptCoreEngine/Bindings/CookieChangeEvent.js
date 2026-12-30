// CookieChangeEvent, which the window's cookieStore fires when cookies its URL sees change.
// Defined only when the page gives cookies, as CookieStore is.
// https://cookiestore.spec.whatwg.org/#CookieChangeEvent
(function (native, bindings) {
  "use strict";

  if (!native.hasCookieStore()) return;

  const lists = new WeakMap();

  // The CookieListItem dictionary: a member not given stays out of it.
  function cookieListItem(value) {
    const item = {};
    if (value === undefined || value === null) return item;
    if (typeof value !== "object" && typeof value !== "function") {
      throw new TypeError("A cookie in the list must be an object");
    }
    for (const member of ["name", "value"]) {
      const given = value[member];
      if (given !== undefined) item[member] = bindings.usvString(given);
    }
    return item;
  }

  // A CookieList, as the attribute's frozen array.
  // https://webidl.spec.whatwg.org/#es-sequence
  function cookieList(value) {
    if (value === undefined) return Object.freeze([]);
    if (value === null || (typeof value !== "object" && typeof value !== "function")) {
      throw new TypeError("The cookies must be a sequence");
    }
    const items = [];
    for (const item of value) items.push(cookieListItem(item));
    return Object.freeze(items);
  }

  function listsOf(event) {
    const found = lists.get(event);
    if (found === undefined) throw new TypeError("Illegal invocation");
    return found;
  }

  class CookieChangeEvent extends bindings.interfaces.Event {
    constructor(type, eventInitDict = {}) {
      if (arguments.length === 0) throw new TypeError("CookieChangeEvent needs a type");
      const options = eventInitDict ?? {};
      super(type, options);
      const changed = cookieList(options.changed);
      lists.set(this, { changed, deleted: cookieList(options.deleted) });
    }

    get changed() { return listsOf(this).changed; }
    get deleted() { return listsOf(this).deleted; }
  }
  Object.defineProperty(CookieChangeEvent.prototype, Symbol.toStringTag, { value: "CookieChangeEvent", configurable: true });
  bindings.expose("CookieChangeEvent", CookieChangeEvent);
})
