// XMLHttpRequest, its request sent through the page's fetcher as fetch() sends one, its body
// read a piece at a time as it arrives. Header rules, URL parsing, MIME types, and text
// decoding are the page's. Defined only when the page gives a fetcher, header rules, and a
// URL parser. A synchronous request waits for the page's fetcher to answer before send()
// returns.
// https://xhr.spec.whatwg.org/
(function (native, bindings) {
  "use strict";

  if (!native.hasFetcher() || !native.hasHeaderRules() || !native.hasURLParsing()) return;

  const { makeDOMException } = bindings;
  const making = bindings.makingXMLHttpRequestEventTarget;
  const dispatch = bindings.interfaces.EventTarget.prototype.dispatchEvent;
  const states = new WeakMap();
  const failure = Symbol("failure");
  const responseTypes = ["", "arraybuffer", "blob", "document", "json", "text"];
  const nullBodyStatuses = [101, 103, 204, 205, 304];
  // The least time between two rounds of a loading body's events, in milliseconds.
  const loadingEventInterval = 50;
  const readyStates = { UNSENT: 0, OPENED: 1, HEADERS_RECEIVED: 2, LOADING: 3, DONE: 4 };

  function state(xhr) {
    const found = states.get(xhr);
    if (found === undefined) throw new TypeError("Illegal invocation");
    return found;
  }

  const flat = (list) => list.flat();
  const lowercase = (name) => name.replace(/[A-Z]/g, (letter) => letter.toLowerCase());

  function fire(target, type) {
    dispatch.call(target, bindings.trusted(new bindings.interfaces.Event(type)));
  }

  // https://xhr.spec.whatwg.org/#concept-event-fire-progress
  function fireProgress(target, type, transmitted, length) {
    const event = new bindings.interfaces.ProgressEvent(type,
      { lengthComputable: length !== 0, loaded: transmitted, total: length });
    dispatch.call(target, bindings.trusted(event));
  }

  // https://fetch.spec.whatwg.org/#concept-header-list-combine
  function combine(list, name, value) {
    const lowered = lowercase(name);
    const found = list.find((header) => lowercase(header[0]) === lowered);
    if (found === undefined) {
      list.push([name, value]);
      return;
    }
    found[1] = `${found[1]}, ${value}`;
  }

  function stopTimer(current) {
    if (current.timer !== null) native.clearTimer(current.timer);
    current.timer = null;
  }

  // Ends the fetch in flight, if any: the page's fetcher stops it, or the rest of its body.
  function terminate(current) {
    if (current.fetch !== null) {
      if (current.fetch.id !== null) native.cancelFetch(current.fetch.id);
      current.fetch.leaveGroup();
    }
    current.fetch = null;
    stopTimer(current);
  }

  // A request whose window was detached, its document unloaded and no longer fully active:
  // HTML's "abort a document" terminates its fetch, and the tasks that would report the
  // error never run, so it ends without events.
  // https://html.spec.whatwg.org/multipage/document-lifecycle.html#abort-a-document
  function abortedByDocument(current) {
    terminate(current);
    current.sendFlag = false;
    current.response = null;
  }

  // https://xhr.spec.whatwg.org/#request-error-steps
  function requestError(xhr, current, event, exceptionName) {
    current.readyState = 4;
    current.sendFlag = false;
    current.response = null;
    terminate(current);
    if (current.synchronous) throw makeDOMException(exceptionName, `The request failed: ${event}`);
    fire(xhr, "readystatechange");
    if (!current.uploadComplete) {
      current.uploadComplete = true;
      if (current.uploadListener) {
        fireProgress(current.upload, event, 0, 0);
        fireProgress(current.upload, "loadend", 0, 0);
      }
    }
    fireProgress(xhr, event, 0, 0);
    fireProgress(xhr, "loadend", 0, 0);
  }

  // Starts the timeout's timer, for what is left of it since the request was sent.
  function startTimer(xhr, current) {
    stopTimer(current);
    if (current.fetch === null || current.timeout === 0 || !native.hasTimers()) return;
    const fetch = current.fetch;
    const left = Math.max(0, current.timeout - (Date.now() - current.sentAt));
    current.timer = native.startTimer(left, false, () => {
      if (current.fetch !== fetch) return;
      if (bindings.detached) {
        abortedByDocument(current);
        return;
      }
      current.timedOut = true;
      requestError(xhr, current, "timeout", "TimeoutError");
    });
  }

  // The response's MIME type: its Content-Type's, or text/xml.
  // https://xhr.spec.whatwg.org/#response-mime-type
  function responseMIMEType(current) {
    const headers = current.response === null ? [] : current.response.headers;
    const combined = native.headerListGet(flat(headers), "content-type");
    const mimeType = combined === null ? null : bindings.extractMIMETypeFromValue(combined);
    if (mimeType !== null) return mimeType;
    return { essence: "text/xml", serialized: "text/xml", parameters: new Map() };
  }

  // https://xhr.spec.whatwg.org/#final-mime-type
  const finalMIMEType = (current) => current.overrideMIMEType ?? responseMIMEType(current);

  // The charset label of the override MIME type, else of the response MIME type, or null.
  // https://xhr.spec.whatwg.org/#final-charset
  function finalCharset(current) {
    const overridden = current.overrideMIMEType?.parameters.get("charset");
    const label = overridden ?? responseMIMEType(current).parameters.get("charset");
    return label === undefined ? null : label;
  }

  // Bytes decoded by the page's encodings with the Encoding Standard's "decode": a byte order
  // mark names the encoding, else `label` does, else UTF-8.
  // https://encoding.spec.whatwg.org/#decode
  function decode(bytes, label) {
    if (!native.hasTextEncodings()) throw new TypeError("This page has no text encodings");
    return native.decodeWhole(bindings.toByteString(bytes), label);
  }

  // https://xhr.spec.whatwg.org/#text-response
  function textResponse(current) {
    if (current.response === null || current.received === null) return "";
    return decode(current.received, finalCharset(current) ?? "utf-8");
  }

  // https://mimesniff.spec.whatwg.org/#xml-mime-type
  const isXMLEssence = (essence) =>
    essence.endsWith("+xml") || essence === "text/xml" || essence === "application/xml";

  // A document from the response: an HTML document for `responseType` "document" only, and an
  // XML document, null when it is not well-formed. Neither runs its scripts. The text is decoded
  // as the Encoding Standard's "decode" does, a byte order mark first and then the final
  // charset, without the HTML prescan or the XML declaration's encoding.
  // https://xhr.spec.whatwg.org/#document-response
  function documentResponse(current) {
    if (current.response === null || current.received === null) return null;
    const essence = finalMIMEType(current).essence;
    const isHTML = essence === "text/html";
    if (!isHTML && !isXMLEssence(essence)) return null;
    if (isHTML && current.responseType === "") return null;
    const text = decode(current.received, finalCharset(current) ?? "utf-8");
    const urls = current.response.urlList;
    const url = urls.length === 0 ? "about:blank" : urls[urls.length - 1];
    return bindings.wrap(native.parseResponseDocument(text, isHTML, essence, url));
  }

  // https://xhr.spec.whatwg.org/#json-response
  function jsonResponse(current) {
    if (current.received === null) return null;
    try {
      return JSON.parse(bindings.utf8Decode(current.received));
    } catch {
      return failure;
    }
  }

  function responseObject(current) {
    const bytes = current.received ?? new Uint8Array(0);
    switch (current.responseType) {
    case "arraybuffer": return bytes.slice().buffer;
    case "blob": return bindings.makeBlob(bytes.slice(), finalMIMEType(current).serialized);
    case "document": return documentResponse(current) ?? failure;
    case "json": return jsonResponse(current);
    }
    return null;
  }

  // The request body and the Content-Type it implies, as send() extracts them.
  // https://xhr.spec.whatwg.org/#dom-xmlhttprequest-send
  function extract(body) {
    if (bindings.isDocument(body)) {
      const markup = bindings.usvString(bindings.documentMarkup(body));
      return { bytes: bindings.utf8Encode(markup), type: "text/html;charset=UTF-8" };
    }
    return bindings.extractBody(body);
  }

  const isBodyObject = (value) => bindings.blobState(value) !== undefined
    || bindings.formDataEntries(value) !== undefined
    || bindings.urlSearchParamsList(value) !== undefined
    || bindings.isArrayBuffer(value) || ArrayBuffer.isView(value);

  // send()'s argument as Web IDL converts it to `(Document or XMLHttpRequestBodyInit)?`,
  // before the method's steps run: anything else becomes a string, through its toString.
  // https://webidl.spec.whatwg.org/#es-union
  function convertBody(body) {
    if (body === null || body === undefined) return null;
    if (bindings.isDocument(body) || isBodyObject(body)) return body;
    return bindings.usvString(body);
  }

  // The standard rewrites the charset for a document or string body; Blink, Gecko, and WebKit
  // also do it for URLSearchParams, whose body is always UTF-8 (#1734).
  const hasRewrittenCharset = (body) => bindings.isDocument(body)
    || (typeof body !== "object" && typeof body !== "function")
    || (bindings.interfaces.URLSearchParams !== undefined
      && body instanceof bindings.interfaces.URLSearchParams);

  // An author's Content-Type with a charset other than UTF-8 gets UTF-8, through the page's
  // MIME type parser and serializer.
  // https://xhr.spec.whatwg.org/#dom-xmlhttprequest-send (step 4.4)
  function rewriteCharset(headers, authorType) {
    if (!native.hasMIMETypeParsing()) return;
    const rewritten = native.charsetRewrittenToUTF8(authorType);
    if (rewritten === null) return;
    const header = headers.find(([name]) => lowercase(name) === "content-type");
    header[1] = rewritten;
  }

  // `href` with its user name or password set as the URL Standard's setters set them, which
  // leave a URL that cannot have credentials as it was.
  // https://xhr.spec.whatwg.org/#dom-xmlhttprequest-open (step 9)
  function withURLAttribute(href, attribute, value) {
    const changed = native.setURLAttribute(href, attribute, bindings.usvString(value));
    return changed.length === 0 ? href : changed[1];
  }

  // The length of the body that progress events tell: its Content-Length's, or 0 when that is
  // not known. A Content-Encoding makes it unknown, as the header counts the encoded bytes
  // and the events count the decoded ones; so does a body longer than its length, whose
  // encoding a cross-origin response may hide.
  // https://fetch.spec.whatwg.org/#header-list-extract-a-length
  function bodyLength(current, transmitted) {
    const headers = flat(current.response.headers);
    if (native.headerListGet(headers, "content-encoding") !== null) return 0;
    const length = native.headerListExtractLength(headers);
    return length < transmitted ? 0 : length;
  }

  // The progress event is left out when the body's last piece already told its length, as
  // shipping engines do and xhr/send-response-event-order.htm expects.
  // https://xhr.spec.whatwg.org/#handle-response-end-of-body
  function endOfBody(xhr, current, fetch) {
    if (!current.sendFlag || current.fetch !== fetch) return;
    const transmitted = current.received === null ? 0 : current.received.length;
    const length = bodyLength(current, transmitted);
    if (!current.synchronous && fetch.told !== transmitted) fireProgress(xhr, "progress", transmitted, length);
    if (current.fetch !== fetch) return;
    stopTimer(current);
    current.readyState = 4;
    current.sendFlag = false;
    fetch.leaveGroup();
    current.fetch = null;
    fire(xhr, "readystatechange");
    fireProgress(xhr, "load", transmitted, length);
    fireProgress(xhr, "loadend", transmitted, length);
  }

  // The response the page's fetcher answered with: its status, status text, header list,
  // and URL list.
  function responseOf([, status, statusText, headers], urlList) {
    const list = [];
    for (let index = 0; index + 1 < headers.length; index += 2) list.push([headers[index], headers[index + 1]]);
    return { status, statusText, headers: list, urlList };
  }

  const hasNullBody = (current, status) => current.method === "HEAD" || nullBodyStatuses.includes(status);

  // Appends bytes to those received, in a buffer that doubles as it fills.
  function receive(current, bytes) {
    const start = current.received.length;
    const length = start + bytes.length;
    let buffer = current.received.buffer;
    if (length > buffer.byteLength) {
      const grown = new Uint8Array(Math.max(length, 2 * start));
      grown.set(current.received);
      buffer = grown.buffer;
    }
    current.received = new Uint8Array(buffer, 0, length);
    current.received.set(bytes, start);
  }

  // https://xhr.spec.whatwg.org/#ref-for-process-response
  function processResponse(xhr, current, fetch, fields) {
    current.response = responseOf(fields, fields[4]);
    current.readyState = 2;
    fire(xhr, "readystatechange");
    if (current.fetch !== fetch || current.readyState !== 2) return;
    if (hasNullBody(current, current.response.status)) {
      native.cancelFetch(fetch.id);
      endOfBody(xhr, current, fetch);
      return;
    }
    current.received = new Uint8Array(0);
    readBody(xhr, current, fetch);
  }

  // Reads the body a piece at a time, each piece a task, until it ends or the fetch does.
  function readBody(xhr, current, fetch) {
    native.readBody(fetch.id, (kind, bytes) => {
      if (current.fetch !== fetch || fetch.stopped) return;
      if (bindings.detached) {
        abortedByDocument(current);
        return;
      }
      if (kind === "failure") {
        requestError(xhr, current, "error", "NetworkError");
        return;
      }
      if (kind === "end") {
        endOfBody(xhr, current, fetch);
        return;
      }
      processBodyChunk(xhr, current, fetch, bindings.fromByteString(bytes));
      if (current.fetch === fetch) readBody(xhr, current, fetch);
    });
  }

  // The "processBodyChunk" steps of send(), whose events run at most once in
  // `loadingEventInterval`.
  // https://xhr.spec.whatwg.org/#dom-xmlhttprequest-send
  function processBodyChunk(xhr, current, fetch, bytes) {
    receive(current, bytes);
    const now = Date.now();
    if (now - fetch.toldAt < loadingEventInterval) return;
    fetch.toldAt = now;
    current.readyState = 3;
    fire(xhr, "readystatechange");
    if (current.fetch !== fetch) return;
    fetch.told = current.received.length;
    fireProgress(xhr, "progress", fetch.told, bodyLength(current, fetch.told));
  }

  // https://xhr.spec.whatwg.org/#ref-for-process-request-end-of-body
  function requestEndOfBody(current, length) {
    if (current.uploadComplete) return;
    current.uploadComplete = true;
    if (!current.uploadListener) return;
    fireProgress(current.upload, "progress", length, length);
    fireProgress(current.upload, "load", length, length);
    fireProgress(current.upload, "loadend", length, length);
  }

  // A fetch in flight: its ID, once the page's fetcher gave one, what the last progress event
  // told, and when, and whether the document's fetches were stopped.
  const newFetch = () => ({ id: null, told: null, toldAt: -Infinity, stopped: false, leaveGroup() {} });

  // Ends a fetch that the document stopped, as window.stop() does: nothing more of it
  // arrives, and a task tells the request, unless a script opened or aborted it meanwhile.
  function stopFetch(xhr, current, fetch) {
    fetch.stopped = true;
    if (fetch.id !== null) native.cancelFetch(fetch.id);
    stopTimer(current);
    bindings.queueTask?.(() => {
      if (current.fetch === fetch) requestError(xhr, current, "abort", "AbortError");
    });
  }

  function startFetch(xhr, current, bytes) {
    const fetch = newFetch();
    current.fetch = fetch;
    fetch.leaveGroup = bindings.joinFetchGroup(() => stopFetch(xhr, current, fetch));
    current.sentAt = Date.now();
    startTimer(xhr, current);
    const answer = (id, ...answered) => {
      fetch.id = id;
      if (current.fetch !== fetch || fetch.stopped) {
        native.cancelFetch(id);
        return;
      }
      if (bindings.detached) {
        abortedByDocument(current);
        return;
      }
      if (answered.length === 0) {
        requestError(xhr, current, "error", "NetworkError");
        return;
      }
      requestEndOfBody(current, bytes === null ? 0 : bytes.length);
      if (current.fetch !== fetch) return;
      processResponse(xhr, current, fetch, answered);
    };
    fetch.id = native.fetchStreaming(requestFields(current), flat(current.headers),
      bytes === null ? null : bindings.toByteString(bytes), answer);
  }

  // The request's method, URL, mode, credentials, cache, redirect, referrer, referrer
  // policy, integrity, use-CORS-preflight flag (set by the upload listener flag),
  // use-URL-credentials flag (set when the URL includes credentials), and unsafe-request flag
  // (always set), as the page's fetcher takes them.
  // https://xhr.spec.whatwg.org/#dom-xmlhttprequest-send
  const requestFields = (current) => [current.method, current.url, "cors",
    current.withCredentials ? "include" : "same-origin", "default", "follow", "client", "", "",
    current.uploadListener ? "true" : "", current.urlHasCredentials ? "true" : "", "",
    ...(current.blobURLEntry ? bindings.blobURLEntryFields(current.blobURLEntry) : [])];

  // A synchronous request: the page's fetcher answers before the call returns.
  // https://xhr.spec.whatwg.org/#dom-xmlhttprequest-send
  function sendSynchronously(xhr, current, bytes) {
    const fetch = newFetch();
    current.fetch = fetch;
    const answered = native.fetchSynchronously(requestFields(current), flat(current.headers),
      bytes === null ? null : bindings.toByteString(bytes));
    current.uploadComplete = true;
    if (answered.length === 0) {
      requestError(xhr, current, "error", "NetworkError");
      return;
    }
    current.response = responseOf(answered, answered[5]);
    current.received = hasNullBody(current, current.response.status) ? null : bindings.fromByteString(answered[4]);
    endOfBody(xhr, current, fetch);
  }

  class XMLHttpRequest extends bindings.interfaces.XMLHttpRequestEventTarget {
    constructor() {
      super(making);
      states.set(this, {
        readyState: 0, sendFlag: false, synchronous: false, method: "GET", url: null, headers: [],
        timeout: 0, withCredentials: false, upload: new bindings.interfaces.XMLHttpRequestUpload(making),
        uploadComplete: false, uploadListener: false, timedOut: false, response: null, received: null,
        responseType: "", responseObject: undefined, overrideMIMEType: null, fetch: null, timer: null,
        sentAt: 0,
      });
    }

    get readyState() { return state(this).readyState; }

    // https://xhr.spec.whatwg.org/#dom-xmlhttprequest-open
    open(method, url, async = true, username = undefined, password = undefined) {
      const current = state(this);
      if (arguments.length < 2) throw new TypeError("open() needs a method and a URL");
      if (bindings.detached) throw makeDOMException("InvalidStateError", "The document is not fully active");
      const name = bindings.byteString(method);
      const input = bindings.usvString(url);
      const isAsync = arguments.length < 3 ? true : Boolean(async);
      if (!native.isHeaderName(name)) throw makeDOMException("SyntaxError", `"${name}" is not a method`);
      if (bindings.isForbiddenMethod(name)) throw makeDOMException("SecurityError", `"${name}" is forbidden`);
      const parsed = native.parseURL(input, native.documentBaseURL());
      if (parsed.length === 0) throw makeDOMException("SyntaxError", `"${input}" is not a valid URL`);
      if (!isAsync && (current.timeout !== 0 || current.responseType !== "")) {
        throw makeDOMException("InvalidAccessError", "A synchronous request cannot have a timeout or a response type");
      }
      let href = parsed[0];
      if (username !== undefined && username !== null) href = withURLAttribute(href, "username", username);
      if (password !== undefined && password !== null) href = withURLAttribute(href, "password", password);
      terminate(current);
      Object.assign(current, {
        sendFlag: false, uploadListener: false, method: bindings.normalizeMethod(name), url: href,
        urlHasCredentials: native.parseURL(href, null)[2] === "credentials",
        blobURLEntry: bindings.resolveBlobURL?.(href) ?? null,
        synchronous: !isAsync, headers: [], response: null, received: null, responseObject: undefined,
      });
      if (current.readyState !== 1) {
        current.readyState = 1;
        fire(this, "readystatechange");
      }
    }

    // https://xhr.spec.whatwg.org/#dom-xmlhttprequest-setrequestheader
    setRequestHeader(name, value) {
      const current = state(this);
      if (arguments.length < 2) throw new TypeError("setRequestHeader() needs a name and a value");
      const headerName = bindings.byteString(name);
      const headerValue = native.normalizeHeaderValue(bindings.byteString(value));
      if (current.readyState !== 1 || current.sendFlag) {
        throw makeDOMException("InvalidStateError", "The request is not open, or already sent");
      }
      if (!native.isHeaderName(headerName)) throw makeDOMException("SyntaxError", `"${headerName}" is not a header name`);
      if (!native.isHeaderValue(headerValue)) throw makeDOMException("SyntaxError", `"${headerValue}" is not a header value`);
      if (native.isForbiddenRequestHeader(headerName, headerValue)) return;
      combine(current.headers, headerName, headerValue);
    }

    get timeout() { return state(this).timeout; }
    set timeout(value) {
      const current = state(this);
      if (current.synchronous) throw makeDOMException("InvalidAccessError", "A synchronous request has no timeout");
      current.timeout = Number(value) >>> 0;
      startTimer(this, current);
    }

    get withCredentials() { return state(this).withCredentials; }
    set withCredentials(value) {
      const current = state(this);
      if ((current.readyState !== 0 && current.readyState !== 1) || current.sendFlag) {
        throw makeDOMException("InvalidStateError", "The request is already sent");
      }
      current.withCredentials = Boolean(value);
    }

    get upload() { return state(this).upload; }

    // https://xhr.spec.whatwg.org/#dom-xmlhttprequest-send
    send(argument = null) {
      const current = state(this);
      const body = convertBody(argument);
      if (current.readyState !== 1 || current.sendFlag) {
        throw makeDOMException("InvalidStateError", "The request is not open, or already sent");
      }
      let bytes = null;
      if (body !== null && current.method !== "GET" && current.method !== "HEAD") {
        const extracted = extract(body);
        bytes = extracted.bytes;
        const authorType = native.headerListGet(flat(current.headers), "content-type");
        if (authorType === null) {
          if (extracted.type !== null) current.headers.push(["Content-Type", extracted.type]);
        } else if (hasRewrittenCharset(body)) {
          rewriteCharset(current.headers, authorType);
        }
      }
      current.uploadComplete = bytes === null;
      // Only an asynchronous request with a body has upload listeners that count.
      // https://xhr.spec.whatwg.org/#the-send()-method, step 11.2
      current.uploadListener = !current.synchronous && !current.uploadComplete
        && bindings.hasEventListeners(current.upload);
      current.timedOut = false;
      current.sendFlag = true;
      if (current.synchronous) {
        sendSynchronously(this, current, bytes);
        return;
      }
      fireProgress(this, "loadstart", 0, 0);
      if (!current.uploadComplete && current.uploadListener) {
        fireProgress(current.upload, "loadstart", 0, bytes.length);
      }
      if (current.readyState !== 1 || !current.sendFlag) return;
      startFetch(this, current, bytes);
    }

    // https://xhr.spec.whatwg.org/#dom-xmlhttprequest-abort
    abort() {
      const current = state(this);
      terminate(current);
      const inFlight = (current.readyState === 1 && current.sendFlag) || current.readyState === 2
        || current.readyState === 3;
      if (inFlight) requestError(this, current, "abort", "AbortError");
      if (current.readyState === 4) {
        current.readyState = 0;
        current.response = null;
      }
    }

    get responseURL() {
      const response = state(this).response;
      if (response === null || response.urlList.length === 0) return "";
      const url = response.urlList[response.urlList.length - 1];
      const fragment = url.indexOf("#");
      return fragment === -1 ? url : url.slice(0, fragment);
    }

    get status() {
      const response = state(this).response;
      return response === null ? 0 : response.status;
    }

    get statusText() {
      const response = state(this).response;
      return response === null ? "" : response.statusText;
    }

    // https://xhr.spec.whatwg.org/#dom-xmlhttprequest-getresponseheader
    getResponseHeader(name) {
      const current = state(this);
      if (arguments.length < 1) throw new TypeError("getResponseHeader() needs a name");
      const headerName = bindings.byteString(name);
      if (current.response === null) return null;
      return native.headerListGet(flat(current.response.headers), headerName);
    }

    // https://xhr.spec.whatwg.org/#dom-xmlhttprequest-getallresponseheaders
    getAllResponseHeaders() {
      const current = state(this);
      if (current.response === null) return "";
      const combined = native.headerListSortAndCombine(flat(current.response.headers));
      const pairs = [];
      for (let index = 0; index + 1 < combined.length; index += 2) {
        pairs.push([combined[index], combined[index + 1]]);
      }
      // Sorted by the legacy-uppercased name, so "_" comes after the letters.
      const uppercased = (name) => name.replace(/[a-z]/g, (letter) => letter.toUpperCase());
      pairs.sort(([first], [second]) => {
        const left = uppercased(first);
        const right = uppercased(second);
        return left < right ? -1 : left > right ? 1 : 0;
      });
      return pairs.map(([name, value]) => `${name}: ${value}\r\n`).join("");
    }

    // https://xhr.spec.whatwg.org/#dom-xmlhttprequest-overridemimetype
    overrideMimeType(mime) {
      const current = state(this);
      if (arguments.length < 1) throw new TypeError("overrideMimeType() needs a MIME type");
      if (current.readyState === 3 || current.readyState === 4) {
        throw makeDOMException("InvalidStateError", "The response is already loading");
      }
      current.overrideMIMEType = bindings.extractMIMETypeFromValue(`${mime}`)
        ?? { essence: "application/octet-stream", serialized: "application/octet-stream", parameters: new Map() };
    }

    get responseType() { return state(this).responseType; }
    set responseType(value) {
      const current = state(this);
      const type = `${value}`;
      if (!responseTypes.includes(type)) return;
      if (current.readyState === 3 || current.readyState === 4) {
        throw makeDOMException("InvalidStateError", "The response is already loading");
      }
      if (current.synchronous) {
        throw makeDOMException("InvalidAccessError", "A synchronous request has no response type");
      }
      current.responseType = type;
    }

    // https://xhr.spec.whatwg.org/#dom-xmlhttprequest-response
    get response() {
      const current = state(this);
      if (current.responseType === "" || current.responseType === "text") {
        if (current.readyState !== 3 && current.readyState !== 4) return "";
        return textResponse(current);
      }
      if (current.readyState !== 4) return null;
      if (current.responseObject === undefined) current.responseObject = responseObject(current);
      return current.responseObject === failure ? null : current.responseObject;
    }

    get responseText() {
      const current = state(this);
      if (current.responseType !== "" && current.responseType !== "text") {
        throw makeDOMException("InvalidStateError", "The response type is not text");
      }
      if (current.readyState !== 3 && current.readyState !== 4) return "";
      return textResponse(current);
    }

    get responseXML() {
      const current = state(this);
      if (current.responseType !== "" && current.responseType !== "document") {
        throw makeDOMException("InvalidStateError", "The response type is not a document");
      }
      if (current.readyState !== 4) return null;
      if (current.responseObject === undefined) current.responseObject = documentResponse(current) ?? failure;
      return current.responseObject === failure ? null : current.responseObject;
    }
  }

  for (const [name, value] of Object.entries(readyStates)) {
    Object.defineProperty(XMLHttpRequest, name, { value, enumerable: true });
    Object.defineProperty(XMLHttpRequest.prototype, name, { value, enumerable: true });
  }
  bindings.defineEventHandler(XMLHttpRequest, "readystatechange", (object) => states.has(object));
  Object.defineProperty(XMLHttpRequest.prototype, Symbol.toStringTag, { value: "XMLHttpRequest", configurable: true });

  bindings.expose("XMLHttpRequest", XMLHttpRequest);
})
