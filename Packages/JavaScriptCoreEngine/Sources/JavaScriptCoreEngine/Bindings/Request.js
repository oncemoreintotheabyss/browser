// Request, its body held whole or a stream (see Body.js). Defined only when the
// page gives both header rules and a URL parser.
// https://fetch.spec.whatwg.org/#request-class
(function (native, bindings) {
  "use strict";

  if (!native.hasHeaderRules() || !native.hasURLParsing()) return;

  const enumerations = {
    cache: ["default", "no-store", "reload", "no-cache", "force-cache", "only-if-cached"],
    credentials: ["omit", "same-origin", "include"],
    duplex: ["half"],
    mode: ["navigate", "same-origin", "no-cors", "cors"],
    priority: ["high", "low", "auto"],
    redirect: ["follow", "error", "manual"],
    referrerPolicy: ["", "no-referrer", "no-referrer-when-downgrade", "same-origin", "origin",
      "strict-origin", "origin-when-cross-origin", "strict-origin-when-cross-origin", "unsafe-url"],
  };

  const requests = new WeakMap();

  function state(request) {
    const found = requests.get(request);
    if (found === undefined) throw new TypeError("Illegal invocation");
    return found;
  }

  function parse(input, base) {
    const parsed = native.parseURL(input, base);
    if (parsed.length === 0) return null;
    return { href: parsed[0], origin: parsed[1], includesCredentials: parsed[2] !== "" };
  }

  function enumeration(name, value) {
    const string = `${value}`;
    if (!enumerations[name].includes(string)) {
      throw new TypeError(`"${string}" is not a valid ${name}`);
    }
    return string;
  }

  // RequestInit, its members read in order as Web IDL converts a dictionary; only the ones
  // present are kept.
  // https://webidl.spec.whatwg.org/#es-dictionary
  function dictionary(init) {
    if (init === undefined || init === null) return {};
    if (typeof init !== "object" && typeof init !== "function") {
      throw new TypeError("RequestInit must be an object");
    }
    const result = {};
    const read = (name, convert) => {
      const value = init[name];
      if (value !== undefined) result[name] = convert(value);
    };
    read("body", (value) => value);
    read("cache", (value) => enumeration("cache", value));
    read("credentials", (value) => enumeration("credentials", value));
    read("duplex", (value) => enumeration("duplex", value));
    read("headers", (value) => value);
    read("integrity", (value) => `${value}`);
    read("keepalive", Boolean);
    read("method", bindings.byteString);
    read("mode", (value) => enumeration("mode", value));
    read("priority", (value) => enumeration("priority", value));
    read("redirect", (value) => enumeration("redirect", value));
    read("referrer", (value) => `${value}`);
    read("referrerPolicy", (value) => enumeration("referrerPolicy", value));
    read("signal", (value) => {
      if (value !== null && !bindings.isAbortSignal(value)) throw new TypeError("signal must be an AbortSignal");
      return value;
    });
    if ("window" in init) result.window = init.window;
    return result;
  }

  // https://fetch.spec.whatwg.org/#forbidden-method
  bindings.isForbiddenMethod = (method) => ["CONNECT", "TRACE", "TRACK"].includes(method.toUpperCase());

  // https://fetch.spec.whatwg.org/#concept-method-normalize
  bindings.normalizeMethod = function (method) {
    const upper = method.toUpperCase();
    return ["DELETE", "GET", "HEAD", "OPTIONS", "POST", "PUT"].includes(upper) ? upper : method;
  };

  function normalizedMethod(method) {
    if (!native.isHeaderName(method)) throw new TypeError("Invalid method: " + method);
    if (bindings.isForbiddenMethod(method)) throw new TypeError("Forbidden method: " + method);
    return bindings.normalizeMethod(method);
  }

  // A body read from a stream cannot go out in a no-cors or navigate request.
  function checkStreamMode(request, body) {
    if (body.bytes === null && body.stream !== null && !["same-origin", "cors"].includes(request.mode)) {
      throw new TypeError("A stream body needs mode same-origin or cors");
    }
  }

  function defaults(url) {
    return {
      method: "GET", url, headerList: [], referrer: "client", referrerPolicy: "",
      mode: "cors", credentials: "same-origin", cache: "default", redirect: "follow",
      integrity: "", keepalive: false, priority: "auto", duplex: "half",
    };
  }

  class Request {
    // https://fetch.spec.whatwg.org/#dom-request
    constructor(input, init = undefined) {
      if (arguments.length < 1) throw new TypeError("Request needs an input");
      const isRequest = typeof input === "object" && input !== null && requests.has(input);
      const options = dictionary(init);
      const base = native.documentBaseURL();
      const page = parse(base, null);
      let request;
      let fallbackMode = null;
      if (!isRequest) {
        const parsed = parse(`${input}`, base);
        if (parsed === null) throw new TypeError("Invalid URL: " + input);
        if (parsed.includesCredentials) throw new TypeError("The URL has credentials");
        request = defaults(parsed.href);
        request.blobURLEntry = bindings.resolveBlobURL?.(parsed.href) ?? null;
        fallbackMode = "cors";
      } else {
        const original = state(input);
        request = { ...original, headerList: original.headerList.map((header) => [...header]) };
      }
      if ("window" in options && options.window !== null) {
        throw new TypeError("window must be null");
      }
      const isInitEmpty = Object.keys(options).length === 0;
      if (!isInitEmpty) {
        if (request.mode === "navigate") request.mode = "same-origin";
        request.referrer = "client";
        request.referrerPolicy = "";
      }
      if (options.referrer !== undefined) {
        if (options.referrer === "") {
          request.referrer = "no-referrer";
        } else {
          const parsed = parse(options.referrer, base);
          if (parsed === null) throw new TypeError("Invalid referrer: " + options.referrer);
          const sameOrigin = page !== null && parsed.origin === page.origin;
          request.referrer = parsed.href === "about:client" || !sameOrigin ? "client" : parsed.href;
        }
      }
      if (options.referrerPolicy !== undefined) request.referrerPolicy = options.referrerPolicy;
      const mode = options.mode ?? fallbackMode;
      if (mode === "navigate") throw new TypeError("mode cannot be navigate");
      if (mode !== null) request.mode = mode;
      if (options.credentials !== undefined) request.credentials = options.credentials;
      if (options.cache !== undefined) request.cache = options.cache;
      if (request.cache === "only-if-cached" && request.mode !== "same-origin") {
        throw new TypeError("only-if-cached needs mode same-origin");
      }
      if (options.redirect !== undefined) request.redirect = options.redirect;
      if (options.integrity !== undefined) request.integrity = options.integrity;
      if (options.keepalive !== undefined) request.keepalive = options.keepalive;
      if (options.method !== undefined) request.method = normalizedMethod(options.method);
      if (options.priority !== undefined) request.priority = options.priority;

      const headers = new bindings.interfaces.Headers();
      const headersState = bindings.headersState(headers);
      headersState.list = request.headerList;
      headersState.guard = "request";
      if (request.mode === "no-cors") {
        if (!["GET", "HEAD", "POST"].includes(request.method)) {
          throw new TypeError("no-cors needs a CORS-safelisted method");
        }
        headersState.guard = "request-no-cors";
      }
      requests.set(this, request);
      let followed = isRequest ? state(input).signal : null;
      if (options.signal !== undefined) followed = options.signal;
      request.signal = bindings.dependentAbortSignal(followed === null ? [] : [followed]);
      request.headers = headers;
      bindings.setBodyHeaders(this, headers);
      if (!isInitEmpty) {
        const given = options.headers !== undefined ? options.headers : request.headerList.slice();
        headersState.list = [];
        request.headerList = headersState.list;
        if (typeof given === "object" && given !== null && given instanceof bindings.interfaces.Headers) {
          for (const [name, value] of bindings.headersState(given).list) headers.append(name, value);
        } else if (options.headers !== undefined) {
          bindings.fillHeaders(headers, given);
        } else {
          for (const [name, value] of given) headers.append(name, value);
        }
      }

      const inputBody = isRequest ? bindings.bodyOf(input) : undefined;
      const hasInputBody = inputBody !== undefined && (inputBody.bytes !== null || inputBody.stream !== null);
      const hasInitBody = options.body !== undefined && options.body !== null;
      if ((hasInitBody || hasInputBody) && (request.method === "GET" || request.method === "HEAD")) {
        throw new TypeError("A GET or HEAD request cannot have a body");
      }
      bindings.setBody(this, null);
      if (hasInitBody) {
        if (request.keepalive && bindings.isReadableStream(options.body)) {
          throw new TypeError("A keepalive request cannot have a stream body");
        }
        const extracted = bindings.extractBody(options.body);
        if (extracted.bytes === null && options.duplex === undefined) {
          throw new TypeError("A stream body needs duplex: \"half\"");
        }
        checkStreamMode(request, extracted);
        bindings.setBody(this, extracted.bytes, extracted.stream ?? null);
        if (extracted.type !== null && !headers.has("content-type")) {
          headers.append("content-type", extracted.type);
        }
      } else if (hasInputBody) {
        checkStreamMode(request, inputBody);
        if (bindings.isBodyUnusable(inputBody)) throw new TypeError("The input's body has already been read");
        bindings.takeBody(input, this);
      }
    }

    get method() { return state(this).method; }
    get url() { return state(this).url; }
    get headers() { return state(this).headers; }
    get destination() { state(this); return ""; }
    get referrer() {
      const { referrer } = state(this);
      if (referrer === "no-referrer") return "";
      if (referrer === "client") return "about:client";
      return referrer;
    }
    get referrerPolicy() { return state(this).referrerPolicy; }
    get mode() { return state(this).mode; }
    get credentials() { return state(this).credentials; }
    get cache() { return state(this).cache; }
    get redirect() { return state(this).redirect; }
    get integrity() { return state(this).integrity; }
    get keepalive() { return state(this).keepalive; }
    get isReloadNavigation() { state(this); return false; }
    get isHistoryNavigation() { state(this); return false; }
    get duplex() { return state(this).duplex; }
    get signal() { return state(this).signal; }

    // https://fetch.spec.whatwg.org/#dom-request-clone
    clone() {
      const body = bindings.bodyOf(this);
      if (bindings.isBodyUnusable(body)) throw new TypeError("Body has already been read");
      // The copy is made without a body, so that it does not take this one's, then gets a clone.
      bindings.setBody(this, null);
      const copy = new Request(this);
      bindings.setBody(this, body.bytes, body.stream);
      bindings.cloneBody(this, copy);
      return copy;
    }
  }
  bindings.mixin(Request, bindings.Body);
  // The blob URL entry the request's URL resolved to when it was parsed, or null.
  bindings.requestBlobURLEntry = (request) => state(request).blobURLEntry ?? null;
  Object.defineProperty(Request.prototype, Symbol.toStringTag, { value: "Request", configurable: true });

  bindings.expose("Request", Request);
})
