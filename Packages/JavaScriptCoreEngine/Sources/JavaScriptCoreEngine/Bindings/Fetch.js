// fetch(), through the page's Fetch: the request is made as the Request constructor makes it,
// its body read whole, and the page's answer becomes a Response. Defined only when the page
// gives a fetcher, header rules, and a URL parser.
// https://fetch.spec.whatwg.org/#fetch-method
(function (native, bindings) {
  "use strict";

  if (!native.hasFetcher() || !native.hasHeaderRules() || !native.hasURLParsing()) return;

  const toByteString = (bytes) => {
    let text = "";
    for (let start = 0; start < bytes.length; start += 8192) {
      text += String.fromCharCode.apply(null, bytes.subarray(start, start + 8192));
    }
    return text;
  };

  // The referrer as the request holds it: "client", "no-referrer", or a URL.
  const referrerOf = (request) => {
    const referrer = request.referrer;
    if (referrer === "about:client") return "client";
    return referrer === "" ? "no-referrer" : referrer;
  };

  // Sends the request with its body's bytes, or null for a null body.
  function send(request, bytes, answer) {
    const fields = [request.method, request.url, request.mode, request.credentials, request.cache,
      request.redirect, referrerOf(request), request.referrerPolicy, request.integrity];
    const headers = [];
    for (const [name, value] of bindings.headersState(request.headers).list) headers.push(name, value);
    native.fetch(fields, headers, bytes === null ? null : toByteString(bytes), answer);
  }

  // Reads the request's body whole, then calls `then` with its bytes or null.
  function readBody(request, then, fail) {
    const body = bindings.bodyOf(request);
    if (body.stream !== null) {
      bindings.readWholeStream(body.stream, then, fail);
      return;
    }
    then(body.bytes);
  }

  function fetch(input, init = undefined) {
    return new Promise((resolve, reject) => {
      const request = new bindings.interfaces.Request(input, init);
      const signal = request.signal;
      if (signal.aborted) {
        reject(signal.reason);
        return;
      }
      let settled = false;
      const settle = (action, value) => {
        if (settled) return;
        settled = true;
        action(value);
      };
      bindings.addAbortAlgorithm(signal, () => settle(reject, signal.reason));
      const answer = (...fields) => {
        if (fields.length === 0) {
          settle(reject, new TypeError("Failed to fetch"));
          return;
        }
        settle(resolve, bindings.makeFetchedResponse(fields, request.method));
      };
      readBody(request, (bytes) => {
        if (!settled) send(request, bytes, answer);
      }, (reason) => settle(reject, reason));
    });
  }

  Object.defineProperty(globalThis, "fetch", { value: fetch, writable: true, configurable: true, enumerable: true });
})
