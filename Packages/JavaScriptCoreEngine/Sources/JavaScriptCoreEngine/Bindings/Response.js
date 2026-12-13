// Response, its body held whole or a stream (see Body.js). `Response.redirect()` needs the page's URL
// parser.
// https://fetch.spec.whatwg.org/#response-class
(function (native, bindings) {
  "use strict";

  if (!native.hasHeaderRules()) return;

  const nullBodyStatuses = [101, 103, 204, 205, 304];
  const responses = new WeakMap();

  function state(response) {
    const found = responses.get(response);
    if (found === undefined) throw new TypeError("Illegal invocation");
    return found;
  }

  // reason-phrase: HTAB, SP, VCHAR, and obs-text.
  // https://httpwg.org/specs/rfc9112.html#status.line
  function isReasonPhrase(text) {
    for (let index = 0; index < text.length; index++) {
      const code = text.charCodeAt(index);
      if (code === 0x09 || (code >= 0x20 && code <= 0x7E) || (code >= 0x80 && code <= 0xFF)) continue;
      return false;
    }
    return true;
  }

  // https://webidl.spec.whatwg.org/#es-unsigned-short
  function unsignedShort(value) {
    const number = Number(value);
    if (!Number.isFinite(number)) return 0;
    const integer = Math.trunc(number);
    return ((integer % 65536) + 65536) % 65536;
  }

  // https://fetch.spec.whatwg.org/#initialize-a-response
  function initialize(response, init, body) {
    const status = init.status === undefined ? 200 : unsignedShort(init.status);
    if (status < 200 || status > 599) throw new RangeError("Status must be 200 to 599");
    const statusText = init.statusText === undefined ? "" : bindings.byteString(init.statusText);
    if (!isReasonPhrase(statusText)) throw new TypeError("Invalid status text");
    const current = state(response);
    current.status = status;
    current.statusText = statusText;
    if (init.headers !== undefined) bindings.fillHeaders(current.headers, init.headers);
    if (body === null) return;
    if (nullBodyStatuses.includes(status)) throw new TypeError("This status has no body");
    bindings.setBody(response, body.bytes, body.stream ?? null);
    if (body.type !== null && !current.headers.has("content-type")) {
      current.headers.append("content-type", body.type);
    }
  }

  // https://webidl.spec.whatwg.org/#es-dictionary
  function dictionary(init) {
    if (init === undefined || init === null) return {};
    if (typeof init !== "object" && typeof init !== "function") {
      throw new TypeError("ResponseInit must be an object");
    }
    return { headers: init.headers, status: init.status, statusText: init.statusText };
  }

  function make(type, guard) {
    const response = Object.create(Response.prototype);
    const headers = new bindings.interfaces.Headers();
    bindings.headersState(headers).guard = guard;
    responses.set(response, { type, status: 200, statusText: "", headers, urlList: [] });
    bindings.setBody(response, null);
    bindings.setBodyHeaders(response, headers);
    return response;
  }

  // The Response fetch() resolves with, from the page's answer: its type, status, status
  // text, flat header list, body as a byte string, and URL list. Its headers are immutable.
  // An opaque response, a null body status, and a HEAD request's response have a null body.
  // https://fetch.spec.whatwg.org/#fetch-method
  bindings.makeFetchedResponse = function ([type, status, statusText, headers, body, urlList], method) {
    const response = make(type, "immutable");
    const current = state(response);
    current.status = status;
    current.statusText = statusText;
    current.urlList = urlList;
    const list = bindings.headersState(current.headers).list;
    for (let index = 0; index + 1 < headers.length; index += 2) list.push([headers[index], headers[index + 1]]);
    const isNullBody = type === "opaque" || type === "opaqueredirect" || method === "HEAD"
      || nullBodyStatuses.includes(status);
    if (isNullBody) return response;
    const bytes = new Uint8Array(body.length);
    for (let index = 0; index < body.length; index++) bytes[index] = body.charCodeAt(index);
    bindings.setBody(response, bytes);
    return response;
  };

  class Response {
    constructor(body = null, init = undefined) {
      const options = dictionary(init);
      const headers = new bindings.interfaces.Headers();
      bindings.headersState(headers).guard = "response";
      responses.set(this, { type: "default", status: 200, statusText: "", headers, urlList: [] });
      bindings.setBody(this, null);
      bindings.setBodyHeaders(this, headers);
      initialize(this, options, body === null || body === undefined ? null : bindings.extractBody(body));
    }

    static error() {
      const response = make("error", "immutable");
      state(response).status = 0;
      return response;
    }

    // https://fetch.spec.whatwg.org/#dom-response-redirect
    static redirect(url, status = 302) {
      if (!native.hasURLParsing()) throw new TypeError("This realm cannot parse URLs");
      const parsed = native.parseURL(`${url}`, native.documentURL());
      if (parsed.length === 0) throw new TypeError("Invalid URL: " + url);
      const code = unsignedShort(status);
      if (![301, 302, 303, 307, 308].includes(code)) throw new RangeError("Not a redirect status");
      const response = make("default", "immutable");
      state(response).status = code;
      bindings.headersState(state(response).headers).list.push(["location", parsed[0]]);
      return response;
    }

    // https://fetch.spec.whatwg.org/#dom-response-json
    static json(data, init = undefined) {
      const text = JSON.stringify(data);
      if (text === undefined) throw new TypeError("The data cannot be serialized as JSON");
      const response = make("default", "response");
      initialize(response, dictionary(init), { bytes: bindings.utf8Encode(text), type: "application/json" });
      return response;
    }

    get type() { return state(this).type; }
    // https://fetch.spec.whatwg.org/#dom-response-url
    get url() {
      const { urlList } = state(this);
      if (urlList.length === 0) return "";
      const url = urlList[urlList.length - 1];
      const fragment = url.indexOf("#");
      return fragment === -1 ? url : url.slice(0, fragment);
    }
    get redirected() { return state(this).urlList.length > 1; }
    get status() { return state(this).status; }
    get ok() { const { status } = state(this); return status >= 200 && status <= 299; }
    get statusText() { return state(this).statusText; }
    get headers() { return state(this).headers; }

    // https://fetch.spec.whatwg.org/#dom-response-clone
    clone() {
      const current = state(this);
      const body = bindings.bodyOf(this);
      if (bindings.isBodyUnusable(body)) throw new TypeError("Body has already been read");
      const copy = make(current.type, bindings.headersState(current.headers).guard);
      const copied = state(copy);
      copied.status = current.status;
      copied.statusText = current.statusText;
      copied.urlList = current.urlList.slice();
      for (const [name, value] of bindings.headersState(current.headers).list) {
        bindings.headersState(copied.headers).list.push([name, value]);
      }
      bindings.cloneBody(this, copy);
      return copy;
    }
  }
  bindings.mixin(Response, bindings.Body);
  Object.defineProperty(Response.prototype, Symbol.toStringTag, { value: "Response", configurable: true });

  bindings.expose("Response", Response);
})
