// CookieStore and the window's cookieStore, over the page's cookies: the methods convert their
// arguments as Web IDL says and the page answers, running the method steps and the algorithms.
// Defined only when the page gives cookies, which it does not for a non-secure context.
// https://cookiestore.spec.whatwg.org/#CookieStore
(function (native, bindings) {
  "use strict";

  if (!native.hasCookieStore()) return;

  const making = Symbol("making a CookieStore");
  const handlers = new WeakMap();
  const sameSiteValues = ["strict", "lax", "none"];

  // A dictionary argument: undefined and null are empty, and anything else must be an object.
  // https://webidl.spec.whatwg.org/#es-dictionary
  function dictionary(value) {
    if (value === undefined || value === null) return {};
    if (typeof value !== "object" && typeof value !== "function") {
      throw new TypeError("The options must be an object");
    }
    return value;
  }

  // Whether an overloaded method's first argument picks its dictionary overload rather than
  // its USVString one.
  // https://webidl.spec.whatwg.org/#es-overloads
  const picksDictionary = (value) =>
    value === undefined || value === null || typeof value === "object" || typeof value === "function";

  const optionalString = (value) => (value === undefined ? null : bindings.usvString(value));
  const nullableString = (value) => (value === undefined || value === null ? null : bindings.usvString(value));

  function required(options, member) {
    const value = options[member];
    if (value === undefined) throw new TypeError(`The options need a ${member}`);
    return bindings.usvString(value);
  }

  // A DOMHighResTimeStamp, a restricted double.
  // https://webidl.spec.whatwg.org/#es-double
  function timestamp(value) {
    if (value === undefined || value === null) return null;
    const number = Number(value);
    if (!Number.isFinite(number)) throw new TypeError("The timestamp must be finite");
    return number;
  }

  // A long long, as ConvertToInt with 64 bits.
  // https://webidl.spec.whatwg.org/#es-long-long
  function longLong(value) {
    if (value === undefined || value === null) return null;
    const number = Number(value);
    return Number.isFinite(number) ? Math.trunc(number) + 0 : 0;
  }

  function sameSite(value) {
    if (value === undefined) return "strict";
    const text = `${value}`;
    if (!sameSiteValues.includes(text)) throw new TypeError(`"${text}" is not a CookieSameSite value`);
    return text;
  }

  // The CookieStoreGetOptions dictionary, its members in lexicographic order.
  function getOptions(value) {
    const options = dictionary(value);
    return { name: optionalString(options.name), url: optionalString(options.url) };
  }

  // The CookieInit dictionary.
  function cookieInit(value) {
    const options = dictionary(value);
    const domain = nullableString(options.domain);
    const expires = timestamp(options.expires);
    const maxAge = longLong(options.maxAge);
    const name = required(options, "name");
    const partitioned = Boolean(options.partitioned);
    const path = options.path === undefined ? "/" : bindings.usvString(options.path);
    const site = sameSite(options.sameSite);
    return { domain, expires, maxAge, name, partitioned, path, sameSite: site, value: required(options, "value") };
  }

  // The CookieStoreDeleteOptions dictionary.
  function deleteOptions(value) {
    const options = dictionary(value);
    const domain = nullableString(options.domain);
    const name = required(options, "name");
    const partitioned = Boolean(options.partitioned);
    const path = options.path === undefined ? "/" : bindings.usvString(options.path);
    return { domain, name, partitioned, path };
  }

  // A promise the page settles: `start(answer)` sends the arguments, and `answer` gets the
  // rejection's name and message, or "" and what the promise resolves with.
  function pageAnswer(start) {
    return new Promise((resolve, reject) => {
      start((rejection, message, result) => {
        if (rejection === "SecurityError") reject(bindings.makeDOMException("SecurityError", message));
        else if (rejection !== "") reject(new TypeError(message));
        else resolve(result);
      });
    });
  }

  // A promise rejected with what checking the receiver or converting the arguments threw.
  // https://webidl.spec.whatwg.org/#dfn-create-operation-function
  function converted(store, convert, start) {
    let argumentsForPage;
    try {
      checkThis(store);
      argumentsForPage = convert();
    } catch (error) {
      return Promise.reject(error);
    }
    return pageAnswer((answer) => start(argumentsForPage, answer));
  }

  // The page's flat list of names and values as CookieListItem dictionaries.
  function cookieList(flat) {
    const list = [];
    for (let index = 0; index + 1 < flat.length; index += 2) {
      list.push({ name: flat[index], value: flat[index + 1] });
    }
    return list;
  }

  function query(store, firstArgument, isGetAll) {
    return converted(
      store,
      () => (picksDictionary(firstArgument) ? getOptions(firstArgument)
        : { name: bindings.usvString(firstArgument), url: null }),
      (options, answer) => native.cookieStoreQuery(options.name, options.url, isGetAll, (rejection, message, flat) => {
        const list = rejection === "" ? cookieList(flat) : [];
        answer(rejection, message, isGetAll ? list : (list[0] ?? null));
      }));
  }

  function checkThis(store) {
    if (!handlers.has(store)) throw new TypeError("Illegal invocation");
  }

  class CookieStore extends bindings.interfaces.EventTarget {
    constructor(token = undefined) {
      if (token !== making) throw new TypeError("Illegal constructor");
      super();
      handlers.set(this, { handler: null, listener: null });
    }

    get(options = undefined) {
      return query(this, options, false);
    }

    getAll(options = undefined) {
      return query(this, options, true);
    }

    set(first, ...rest) {
      const count = arguments.length;
      return converted(this, () => {
        if (count === 0) throw new TypeError("set() needs arguments");
        if (count === 1) return cookieInit(first);
        return cookieInit({ name: bindings.usvString(first), value: bindings.usvString(rest[0]) });
      }, (cookie, answer) => native.cookieStoreSet(
        [cookie.name, cookie.value, cookie.path, cookie.sameSite], cookie.domain, cookie.expires,
        cookie.maxAge, cookie.partitioned, (rejection, message) => answer(rejection, message, undefined)));
    }

    delete(first) {
      const count = arguments.length;
      return converted(this, () => {
        if (count === 0) throw new TypeError("delete() needs an argument");
        return picksDictionary(first) ? deleteOptions(first) : deleteOptions({ name: first });
      }, (options, answer) => native.cookieStoreDelete(
        options.name, options.domain, options.path, options.partitioned,
        (rejection, message) => answer(rejection, message, undefined)));
    }

    get onchange() {
      checkThis(this);
      return handlers.get(this).handler;
    }

    set onchange(value) {
      checkThis(this);
      const state = handlers.get(this);
      state.handler = typeof value === "function" || (typeof value === "object" && value !== null) ? value : null;
      if (state.listener === null) {
        state.listener = (event) => {
          if (typeof state.handler === "function") state.handler.call(this, event);
        };
        this.addEventListener("change", state.listener);
      }
    }
  }
  Object.defineProperty(CookieStore.prototype, Symbol.toStringTag, { value: "CookieStore", configurable: true });
  bindings.expose("CookieStore", CookieStore);

  // [SecureContext, SameObject] readonly attribute CookieStore cookieStore.
  const cookieStore = new CookieStore(making);
  // Defined from a literal's getter, so that it is named "get cookieStore".
  const attribute = {
    get cookieStore() {
      if (this !== undefined && this !== null && this !== globalThis && this !== bindings.window) {
        throw new TypeError("Illegal invocation");
      }
      return cookieStore;
    },
  };
  Object.defineProperty(globalThis, "cookieStore", Object.getOwnPropertyDescriptor(attribute, "cookieStore"));

  // Fires a change event at the store: `changed` the page's flat list of names and values,
  // `deleted` the names of the cookies removed, whose items have no value.
  // https://cookiestore.spec.whatwg.org/#fire-a-change-event
  bindings.fireCookieChange = function (changed, deleted) {
    const event = new bindings.interfaces.CookieChangeEvent("change", {
      changed: cookieList(changed), deleted: deleted.map((name) => ({ name })),
    });
    bindings.runTaskSteps(bindings.dispatchSteps(cookieStore, bindings.trusted(event)));
  };
})
