// fetch(), through the page's Fetch: the request is made as the Request constructor makes it,
// its body read whole, and the page's answer becomes a Response whose body is read from the
// page as its stream pulls. Aborting the request's signal cancels the fetch, or errors the
// response's body and cancels the rest of it. Defined only when the page gives a fetcher,
// header rules, and a URL parser.
// https://fetch.spec.whatwg.org/#fetch-method
(function (native, bindings) {
  "use strict";

  if (!native.hasFetcher() || !native.hasHeaderRules() || !native.hasURLParsing()) return;

  // The referrer as the request holds it: "client", "no-referrer", or a URL.
  const referrerOf = (request) => {
    const referrer = request.referrer;
    if (referrer === "about:client") return "client";
    return referrer === "" ? "no-referrer" : referrer;
  };

  const blobURLEntryFields = (request) => {
    const entry = bindings.requestBlobURLEntry(request);
    return entry === null ? [] : bindings.blobURLEntryFields(entry);
  };

  // Sends the request with its body's bytes, or null for a null body, and returns the
  // fetch's ID.
  function send(request, bytes, answer) {
    const fields = [request.method, request.url, request.mode, request.credentials, request.cache,
      request.redirect, referrerOf(request), request.referrerPolicy, request.integrity, "", "",
      ...blobURLEntryFields(request)];
    const headers = [];
    for (const [name, value] of bindings.headersState(request.headers).list) headers.push(name, value);
    return native.fetchStreaming(fields, headers, bytes === null ? null : bindings.toByteString(bytes), answer);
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

  // The response's body as the page reads it, a piece each time the stream pulls, and a
  // function that errors it, for an abort.
  function bodyStream(id) {
    let controller;
    const answered = (kind, bytes) => {
      try {
        if (kind === "bytes") controller.enqueue(bindings.fromByteString(bytes));
        else if (kind === "end") controller.close();
        else controller.error(new TypeError("The response body could not be read"));
      } catch {
        // The stream was errored or cancelled meanwhile.
      }
    };
    const stream = new bindings.interfaces.ReadableStream({
      type: "bytes",
      start(given) { controller = given; },
      pull() {
        return new Promise((resolve) => {
          native.readBody(id, (...piece) => {
            answered(...piece);
            resolve();
          });
        });
      },
      cancel() { native.cancelFetch(id); },
    });
    return { stream, error: (reason) => controller.error(reason) };
  }

  function fetch(input, init = undefined) {
    // An operation of the [Global] Window: any other this, or no input, rejects.
    if (this !== undefined && this !== null && this !== globalThis) return Promise.reject(new TypeError("Illegal invocation"));
    if (arguments.length < 1) return Promise.reject(new TypeError("fetch() needs an input"));
    return start(input, init, "fetch");
  }

  // fetch()'s steps, its resource timing entry marked with `initiatorType`.
  function start(input, init, initiatorType) {
    const startTime = bindings.performanceNow?.();
    return new Promise((resolve, reject) => {
      const request = new bindings.interfaces.Request(input, init);
      const signal = request.signal;
      // https://fetch.spec.whatwg.org/#abort-fetch: a request body that is still readable is
      // cancelled with the reason, there and then.
      if (signal.aborted) {
        reject(signal.reason);
        const requestStream = bindings.bodyOf(request).stream;
        if (requestStream !== null) {
          const record = bindings.readableStreamState(requestStream);
          if (record.state === "readable") {
            bindings.readableStreams.cancel(record, signal.reason).then(undefined, () => {});
          }
        }
        return;
      }
      let settled = false;
      let id = null;
      let body = null;
      const settle = (action, value) => {
        if (settled) return;
        settled = true;
        action(value);
      };
      // https://fetch.spec.whatwg.org/#abort-fetch
      bindings.addAbortAlgorithm(signal, () => {
        settle(reject, signal.reason);
        if (body !== null) body.error(signal.reason);
        if (id !== null) native.cancelFetch(id);
      });
      const answer = (answeredID, ...fields) => {
        id = answeredID;
        if (settled) {
          native.cancelFetch(answeredID);
          return;
        }
        if (fields.length === 0) {
          settle(reject, new TypeError("Failed to fetch"));
          return;
        }
        // https://fetch.spec.whatwg.org/#finalize-and-report-timing, when the response comes
        // rather than when its body ends: a body no one reads, a beacon's, may never end.
        if (startTime !== undefined) bindings.markResourceTiming(request.url, initiatorType, startTime);
        const made = bodyStream(answeredID);
        const response = bindings.makeFetchedResponse(fields, request.method, made.stream);
        // An opaque response's body is only hidden: its fetch goes on until it ends or the
        // signal aborts it. Any other null body has nothing to read.
        if (bindings.bodyOf(response).stream === made.stream) body = made;
        else if (response.type !== "opaque") native.cancelFetch(answeredID);
        settle(resolve, response);
      };
      readBody(request, (bytes) => {
        if (!settled) id = send(request, bytes, answer);
      }, (reason) => settle(reject, reason));
    });
  }

  bindings.fetch = fetch;
  // A fetch another API starts, such as sendBeacon(), with its own initiator type.
  bindings.fetchAs = (request, initiatorType) => start(request, undefined, initiatorType);
  Object.defineProperty(globalThis, "fetch", { value: fetch, writable: true, configurable: true, enumerable: true });
})
