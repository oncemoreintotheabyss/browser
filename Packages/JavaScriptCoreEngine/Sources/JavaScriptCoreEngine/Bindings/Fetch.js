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

  // The most body bytes this window's keepalive requests in flight may carry together, and
  // how many they carry now: a request is in flight until its response's body ends, or until
  // its response comes when the page cannot read that body.
  // https://fetch.spec.whatwg.org/#http-network-or-cache-fetch
  const keepaliveQuota = 65536;
  let keepaliveBytesInFlight = 0;

  bindings.keepaliveRoomFor = (size) => keepaliveBytesInFlight + size <= keepaliveQuota;

  // Counts `size` bytes as in flight, and returns the function that stops counting them.
  function reserveKeepalive(size) {
    keepaliveBytesInFlight += size;
    let released = false;
    return () => {
      if (released) return;
      released = true;
      keepaliveBytesInFlight -= size;
    };
  }

  const blobURLEntryFields = (request) => {
    const entry = bindings.requestBlobURLEntry(request);
    return entry === null ? [] : bindings.blobURLEntryFields(entry);
  };

  // Sends the request with its body's bytes, or null for a null body, and returns the
  // fetch's ID. One that is not `isUnsafe` needs no CORS preflight for its headers.
  function send(request, bytes, isUnsafe, answer) {
    const fields = [request.method, request.url, request.mode, request.credentials, request.cache,
      request.redirect, referrerOf(request), request.referrerPolicy, request.integrity, "", "",
      isUnsafe ? "" : "safe", ...blobURLEntryFields(request)];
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
  // function that errors it, for an abort. `ended` is called once the body ends, fails, or
  // is cancelled.
  function bodyStream(id, ended) {
    let controller;
    const answered = (kind, bytes) => {
      if (kind !== "bytes") ended();
      try {
        if (kind === "bytes") controller.enqueue(bindings.fromByteString(bytes));
        else if (kind === "end") controller.close();
        else controller.error(new TypeError("The response body could not be read"));
      } catch {
        // The stream was errored or cancelled meanwhile.
      }
    };
    const stream = new bindings.interfaces.ReadableStream({
      __proto__: null,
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
      cancel() {
        ended();
        native.cancelFetch(id);
      },
    });
    return {
      stream,
      error: (reason) => {
        ended();
        controller.error(reason);
      },
    };
  }

  function fetch(input, init = undefined) {
    // An operation of the [Global] Window: any other this, or no input, rejects.
    if (this !== undefined && this !== null && bindings.windowOf(this) !== globalThis) return Promise.reject(new TypeError("Illegal invocation"));
    if (arguments.length < 1) return Promise.reject(new TypeError("fetch() needs an input"));
    return start(input, init, "fetch");
  }

  // fetch()'s steps, its resource timing entry marked with `initiatorType`.
  function start(input, init, initiatorType, isUnsafe = true) {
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
      let fetched = null;
      let releaseKeepalive = () => {};
      let leaveGroup = () => {};
      const finish = () => {
        releaseKeepalive();
        leaveGroup();
      };
      const settle = (action, value) => {
        if (settled) return;
        settled = true;
        action(value);
      };
      // https://fetch.spec.whatwg.org/#abort-fetch
      const abort = (reason) => {
        settle(reject, reason);
        if (body !== null) {
          bindings.abortBody(fetched, reason);
          body.error(reason);
        }
        if (id !== null) native.cancelFetch(id);
        finish();
      };
      bindings.addAbortAlgorithm(signal, () => abort(signal.reason));
      leaveGroup = bindings.joinFetchGroup(
        () => abort(bindings.makeDOMException("AbortError", "The document's fetches were stopped")));
      const answer = (answeredID, ...fields) => {
        id = answeredID;
        if (settled) {
          native.cancelFetch(answeredID);
          return;
        }
        if (fields.length === 0) {
          finish();
          settle(reject, new TypeError("Failed to fetch"));
          return;
        }
        // https://fetch.spec.whatwg.org/#finalize-and-report-timing, when the response comes
        // rather than when its body ends: a body no one reads may never end.
        if (startTime !== undefined) bindings.markResourceTiming(request.url, initiatorType, startTime);
        const made = bodyStream(answeredID, finish);
        const response = bindings.makeFetchedResponse(fields, request.method, made.stream);
        fetched = response;
        // An opaque response's body is only hidden: its fetch goes on until it ends or the
        // signal aborts it. Any other null body has nothing to read.
        if (bindings.bodyOf(response).stream === made.stream) body = made;
        else if (response.type !== "opaque") native.cancelFetch(answeredID);
        if (body === null) finish();
        settle(resolve, response);
      };
      readBody(request, (bytes) => {
        if (settled) return;
        // https://fetch.spec.whatwg.org/#http-network-or-cache-fetch: a keepalive body that
        // would take the requests in flight over the quota is a network error.
        if (request.keepalive && bytes !== null) {
          if (!bindings.keepaliveRoomFor(bytes.length)) {
            finish();
            settle(reject, new TypeError("The keepalive request's body is over the quota"));
            return;
          }
          releaseKeepalive = reserveKeepalive(bytes.length);
        }
        id = send(request, bytes, isUnsafe, answer);
      }, (reason) => {
        finish();
        settle(reject, reason);
      });
    });
  }

  bindings.fetch = fetch;
  // A fetch another API starts, such as sendBeacon(), with its own initiator type.
  bindings.fetchAs = (request, initiatorType) => start(request, undefined, initiatorType);
  // A fetch whose headers the user agent chose, with the unsafe-request flag unset.
  // https://fetch.spec.whatwg.org/#unsafe-request-flag
  bindings.fetchSafely = (request) => start(request, undefined, "fetch", false);
  Object.defineProperty(globalThis, "fetch", { value: fetch, writable: true, configurable: true, enumerable: true });
})
