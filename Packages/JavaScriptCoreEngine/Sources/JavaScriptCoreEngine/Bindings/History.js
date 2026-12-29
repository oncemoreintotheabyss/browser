// History and the window's history: pushState() and replaceState() change the document's URL
// (and so its location) to a URL it can be rewritten to, and keep a clone of the state, which
// `state` then answers; pushState() adds an entry, which `length` counts. The window keeps
// its own entries, and back(), forward(), and go() are not there, since nothing traverses
// them yet. Defined only when the page gives a URL parser.
// https://html.spec.whatwg.org/multipage/nav-history-apis.html#the-history-interface
(function (native, bindings) {
  "use strict";

  if (!native.hasURLParsing()) return;

  const making = Symbol("making a History");
  const histories = new WeakSet();
  const restorationModes = ["auto", "manual"];
  let length = 1;
  let state = null;
  let scrollRestoration = "auto";

  // The history, once its document is fully active.
  function checked(history) {
    if (!histories.has(history)) throw new TypeError("Illegal invocation");
    if (bindings.detached) {
      throw bindings.makeDOMException("SecurityError", "The document is not fully active");
    }
    return history;
  }

  function attributes(url) {
    const flat = native.parseURLRecord(url);
    const found = {};
    for (let index = 0; index + 1 < flat.length; index += 2) found[flat[index]] = flat[index + 1];
    return found;
  }

  // Whether the document's URL may become `target` without a navigation.
  // https://html.spec.whatwg.org/multipage/nav-history-apis.html#can-have-its-url-rewritten
  function canBeRewrittenTo(target) {
    const current = attributes(native.documentURL());
    const parts = ["protocol", "username", "password", "hostname", "port"];
    if (parts.some((part) => current[part] !== target[part])) return false;
    if (target.protocol === "http:" || target.protocol === "https:") return true;
    if (target.protocol === "file:") return current.pathname === target.pathname;
    return current.pathname === target.pathname && current.search === target.search;
  }

  // The URL a push or replace moves the document to: its own when `url` is null or empty.
  function newURL(url) {
    if (url === null || url === "") return native.documentURL();
    const parsed = native.parseURL(url, native.documentBaseURL());
    const failure = () => bindings.makeDOMException("SecurityError", `"${url}" cannot be the document's URL`);
    if (parsed.length === 0) throw failure();
    if (!canBeRewrittenTo(attributes(parsed[0]))) throw failure();
    return parsed[0];
  }

  // https://html.spec.whatwg.org/multipage/nav-history-apis.html#shared-history-push/replace-state-steps
  function pushOrReplace(history, args, replacing) {
    checked(history);
    if (args.length < 2) throw new TypeError("History needs a state and an unused string");
    String(args[1]);
    const url = args[2] === undefined || args[2] === null ? null : bindings.usvString(args[2]);
    const serialized = bindings.serializeWithTransfer(args[0], []).value;
    bindings.updateURLAndHistory(newURL(url), replacing, serialized);
  }

  // The URL and history update steps: the document's URL becomes `url`, in a new entry
  // unless `replacing`, whose state is `entryState`.
  // https://html.spec.whatwg.org/multipage/browsing-the-web.html#url-and-history-update-steps
  bindings.updateURLAndHistory = (url, replacing, entryState) => {
    native.setDocumentURL(url);
    if (!replacing) length += 1;
    state = entryState;
  };

  class History {
    constructor(token = undefined) {
      if (token !== making) bindings.illegalConstructor();
      histories.add(this);
    }

    get length() { checked(this); return length; }

    get scrollRestoration() { checked(this); return scrollRestoration; }

    set scrollRestoration(value) {
      checked(this);
      const mode = String(value);
      if (restorationModes.includes(mode)) scrollRestoration = mode;
    }

    get state() { checked(this); return state; }

    pushState(data, unused, url = null) { pushOrReplace(this, arguments, false); }

    replaceState(data, unused, url = null) { pushOrReplace(this, arguments, true); }
  }
  Object.defineProperty(History.prototype, Symbol.toStringTag, { value: "History", configurable: true });
  bindings.expose("History", History);

  const history = new History(making);
  Object.defineProperty(globalThis, "history", {
    get() { return history; },
    enumerable: true,
    configurable: true
  });
})
