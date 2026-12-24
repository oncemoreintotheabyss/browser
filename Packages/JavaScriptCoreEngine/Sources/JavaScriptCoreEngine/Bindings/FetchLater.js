// fetchLater() and FetchLaterResult: a request queued now and sent through fetch() when its
// activateAfter has passed or when the document unloads, whichever comes first. A queued
// request counts against the document's deferred-fetch quota until it is sent or aborted.
// The window is taken as a top-level traversable's: an iframe's document has a quota of its
// own, not one it shares with its parent or one its parent reserved for it.
// https://fetch.spec.whatwg.org/#deferred-fetching
// https://fetch.spec.whatwg.org/#dom-window-fetchlater
(function (native, bindings) {
  "use strict";

  if (bindings.fetchAs === undefined) return;

  const kibibyte = 1024;
  // A top-level traversable's quota, less the part kept for documents allowed only
  // "deferred-fetch-minimal", and the most one reporting origin may use of it.
  const documentQuota = 640 * kibibyte - 128 * kibibyte;
  const originQuota = 64 * kibibyte;

  // The document's fetch group's deferred fetch records: { request, length, origin, state,
  // notifyInvoked }, the state "pending", "sent", or "aborted".
  const records = [];

  const urlWithoutFragment = (url) => {
    const hash = url.indexOf("#");
    return hash === -1 ? url : url.slice(0, hash);
  };

  // The URL's origin, serialized: two origins of HTTP(S) URLs are the same when these are.
  const originOf = (url) => native.parseURL(url, null)[1] ?? "null";

  // https://fetch.spec.whatwg.org/#total-request-length
  function totalRequestLength(request) {
    let length = urlWithoutFragment(request.url).length;
    const referrer = request.referrer;
    if (referrer !== "" && referrer !== "about:client") length += referrer.length;
    for (const [name, value] of bindings.headersState(request.headers).list) {
      length += name.length + value.length;
    }
    const body = bindings.bodyOf(request);
    if (body.bytes !== null) length += body.bytes.length;
    return length;
  }

  // https://fetch.spec.whatwg.org/#available-deferred-fetch-quota, for a top-level document.
  function availableQuota(origin) {
    let quota = documentQuota;
    let quotaForOrigin = originQuota;
    for (const record of records) {
      if (record.state !== "pending") continue;
      quota -= record.length;
      if (record.origin === origin) quotaForOrigin -= record.length;
    }
    if (quota <= 0) return 0;
    return Math.max(0, Math.min(quota, quotaForOrigin));
  }

  // https://fetch.spec.whatwg.org/#process-a-deferred-fetch. `notify` is false when the
  // document is unloading: the result is not told it was activated.
  function processDeferredFetch(record, notify) {
    if (record.state !== "pending") return;
    record.state = "sent";
    const sent = new bindings.interfaces.Request(record.request, { keepalive: true });
    bindings.fetchAs(sent, "fetch").then((response) => response.arrayBuffer()).catch(() => {});
    if (notify) record.notifyInvoked();
  }

  // https://fetch.spec.whatwg.org/#concept-fetch-group-terminate, as the document unloads.
  bindings.processDeferredFetches = function () {
    for (const record of records) processDeferredFetch(record, false);
  };

  const making = Symbol("making a FetchLaterResult");
  const activatedOf = new WeakMap();

  class FetchLaterResult {
    constructor(token = undefined, isActivated = undefined) {
      if (token !== making) bindings.illegalConstructor();
      activatedOf.set(this, isActivated);
    }

    get activated() {
      const isActivated = activatedOf.get(this);
      if (isActivated === undefined) throw new TypeError("Illegal invocation");
      return isActivated();
    }
  }
  Object.defineProperty(FetchLaterResult.prototype, Symbol.toStringTag, { value: "FetchLaterResult", configurable: true });
  bindings.expose("FetchLaterResult", FetchLaterResult);

  // https://webidl.spec.whatwg.org/#js-double, for DOMHighResTimeStamp.
  function toTimeStamp(value) {
    const number = Number(value);
    if (!Number.isFinite(number)) throw new TypeError("activateAfter is not a finite number");
    return number;
  }

  function fetchLater(input, init = undefined) {
    if (this !== undefined && this !== null && bindings.windowOf(this) !== globalThis) throw new TypeError("Illegal invocation");
    if (arguments.length < 1) throw new TypeError("fetchLater() needs an input");
    const request = new bindings.interfaces.Request(input, init);
    if (request.signal.aborted) throw request.signal.reason;
    let activateAfter = null;
    if (init !== undefined && init !== null && init.activateAfter !== undefined) {
      activateAfter = toTimeStamp(init.activateAfter);
    }
    if (activateAfter !== null && activateAfter < 0) throw new RangeError("activateAfter is negative");
    if (bindings.detached) throw new TypeError("The document is not fully active");
    const url = request.url;
    if (!url.startsWith("http:") && !url.startsWith("https:")) {
      throw new TypeError(`"${url}" is not an HTTP(S) URL`);
    }
    const body = bindings.bodyOf(request);
    if (body.stream !== null && body.bytes === null) {
      throw new TypeError("fetchLater() cannot defer a request whose body is a stream");
    }
    const origin = originOf(url);
    const quota = availableQuota(origin);
    const requested = totalRequestLength(request);
    if (quota < requested) {
      throw bindings.makeQuotaExceededError("The deferred request is over the quota", quota, requested);
    }
    let activated = false;
    const record = {
      request, length: requested, origin, state: "pending",
      notifyInvoked: () => { activated = true; }
    };
    records.push(record);
    if (activateAfter !== null && native.hasTimers()) {
      native.startTimer(Math.min(Math.ceil(activateAfter), 2147483647), false, () => processDeferredFetch(record, true));
    }
    bindings.addAbortAlgorithm(request.signal, () => {
      if (record.state === "pending") record.state = "aborted";
    });
    return new FetchLaterResult(making, () => activated);
  }

  Object.defineProperty(globalThis, "fetchLater", { value: fetchLater, writable: true, configurable: true, enumerable: true });
})
