// EventSource, over the bindings' fetch() without its unsafe-request flag, so that the
// Last-Event-ID header of a reconnection to another origin needs no CORS preflight: the
// event stream read as it arrives, line by line, reconnecting when it ends. Tasks are
// zero-delay timers on the page's timers.
// https://html.spec.whatwg.org/multipage/server-sent-events.html
(function (native, bindings) {
  "use strict";

  if (bindings.fetchSafely === undefined) return;

  const sources = new WeakMap();
  const readyStates = { CONNECTING: 0, OPEN: 1, CLOSED: 2 };
  const defaultReconnectionTime = 3000;

  function state(source) {
    const found = sources.get(source);
    if (found === undefined) throw new TypeError("Illegal invocation");
    return found;
  }

  const queueTask = (steps) => setTimeout(steps, 0);

  function fire(source, event) {
    source.dispatchEvent(bindings.trusted(event));
  }

  // https://html.spec.whatwg.org/multipage/server-sent-events.html#fail-the-connection
  function fail(object) {
    const source = state(object);
    queueTask(() => {
      if (source.readyState === readyStates.CLOSED) return;
      source.readyState = readyStates.CLOSED;
      fire(object, new bindings.interfaces.Event("error"));
    });
  }

  // https://html.spec.whatwg.org/multipage/server-sent-events.html#reestablish-the-connection
  function reestablish(object) {
    const source = state(object);
    queueTask(() => {
      if (source.readyState === readyStates.CLOSED) return;
      source.readyState = readyStates.CONNECTING;
      fire(object, new bindings.interfaces.Event("error"));
      setTimeout(() => {
        if (source.readyState !== readyStates.CONNECTING) return;
        connect(object);
      }, source.reconnectionTime);
    });
  }

  // https://html.spec.whatwg.org/multipage/server-sent-events.html#announce-the-connection
  function announce(object) {
    const source = state(object);
    queueTask(() => {
      if (source.readyState === readyStates.CLOSED) return;
      source.readyState = readyStates.OPEN;
      fire(object, new bindings.interfaces.Event("open"));
    });
  }

  function isEventStream(response) {
    if (native.hasMIMETypeParsing()) {
      return bindings.extractMIMEType(response.headers)?.essence === "text/event-stream";
    }
    const value = response.headers.get("content-type") ?? "";
    return value.split(";")[0].trim().toLowerCase() === "text/event-stream";
  }

  function connect(object) {
    const source = state(object);
    const headers = { Accept: "text/event-stream" };
    // The header value is the ID's UTF-8 bytes.
    if (source.lastEventId !== "") {
      headers["Last-Event-ID"] = bindings.toByteString(bindings.utf8Encode(source.lastEventId));
    }
    source.controller = new bindings.interfaces.AbortController();
    const request = new bindings.interfaces.Request(source.url, {
      mode: "cors",
      credentials: source.withCredentials ? "include" : "same-origin",
      cache: "no-store",
      headers,
      signal: source.controller.signal,
    });
    bindings.fetchSafely(request).then((response) => {
      if (source.readyState === readyStates.CLOSED) return;
      if (response.status !== 200 || !isEventStream(response)) {
        fail(object);
        return;
      }
      announce(object);
      interpret(object, response);
    }, (error) => {
      if (source.readyState === readyStates.CLOSED) return;
      if (isAborted(error) || isFutile(source.url)) fail(object);
      else reestablish(object);
    });
  }

  // Whether the document's fetches were stopped, as window.stop() stops them: an aborted
  // network error, which fails the connection.
  const isAborted = (error) => error.name === "AbortError";

  // A network error the user agent knows will come again, so the connection fails instead
  // of being reestablished: a URL that is not HTTP(S), which fetch() refuses, or one of
  // another origin, which failed CORS or cannot be told apart from it.
  function isFutile(url) {
    if (!url.startsWith("http:") && !url.startsWith("https:")) return true;
    return native.parseURL(url)[1] !== native.parseURL(native.documentBaseURL())[1];
  }

  // Reads the body as it arrives, then reestablishes the connection at its end.
  // https://html.spec.whatwg.org/multipage/server-sent-events.html#event-stream-interpretation
  function interpret(object, response) {
    const source = state(object);
    const origin = native.parseURL(response.url)[1] ?? "";
    const parser = { pending: "", afterCR: false, data: "", type: "", eventId: source.lastEventId };
    const decoder = new bindings.interfaces.TextDecoder("utf-8");
    const reader = response.body.getReader();
    const step = () => reader.read().then(({ value, done }) => {
      if (source.readyState === readyStates.CLOSED) return;
      if (done) {
        reestablish(object);
        return;
      }
      parseText(object, parser, decoder.decode(value, { stream: true }), origin);
      step();
    }, (error) => {
      if (source.readyState === readyStates.CLOSED) return;
      if (isAborted(error)) fail(object);
      else reestablish(object);
    });
    step();
  }

  // Splits text into lines at CRLF, LF, or CR, a CR at a chunk's end waiting for an LF.
  function parseText(object, parser, text, origin) {
    for (const character of text) {
      if (parser.afterCR && character === "\n") {
        parser.afterCR = false;
        continue;
      }
      parser.afterCR = character === "\r";
      if (character === "\r" || character === "\n") {
        parseLine(object, parser, parser.pending, origin);
        parser.pending = "";
      } else {
        parser.pending += character;
      }
    }
  }

  function parseLine(object, parser, line, origin) {
    if (line === "") {
      dispatch(object, parser, origin);
      return;
    }
    if (line.startsWith(":")) return;
    const colon = line.indexOf(":");
    const field = colon === -1 ? line : line.slice(0, colon);
    let value = colon === -1 ? "" : line.slice(colon + 1);
    if (value.startsWith(" ")) value = value.slice(1);
    switch (field) {
      case "event": parser.type = value; break;
      case "data": parser.data += value + "\n"; break;
      case "id": if (!value.includes("\0")) parser.eventId = value; break;
      case "retry": if (/^[0-9]+$/.test(value)) state(object).reconnectionTime = Number(value); break;
      default: break;
    }
  }

  // https://html.spec.whatwg.org/multipage/server-sent-events.html#dispatchMessage
  function dispatch(object, parser, origin) {
    const source = state(object);
    source.lastEventId = parser.eventId;
    if (parser.data === "") {
      parser.type = "";
      return;
    }
    const data = parser.data.endsWith("\n") ? parser.data.slice(0, -1) : parser.data;
    const event = new bindings.interfaces.MessageEvent(parser.type === "" ? "message" : parser.type, {
      data, origin, lastEventId: source.lastEventId,
    });
    parser.data = "";
    parser.type = "";
    queueTask(() => {
      if (source.readyState !== readyStates.CLOSED) fire(object, event);
    });
  }

  class EventSource extends bindings.interfaces.EventTarget {
    // https://html.spec.whatwg.org/multipage/server-sent-events.html#dom-eventsource
    constructor(url, eventSourceInitDict = undefined) {
      if (arguments.length === 0) throw new TypeError("EventSource needs a URL");
      super();
      const parsed = native.parseURL(`${url}`, native.documentBaseURL());
      if (parsed.length === 0) throw bindings.makeDOMException("SyntaxError", `"${url}" is not a valid URL`);
      const withCredentials = Boolean((eventSourceInitDict ?? {}).withCredentials);
      sources.set(this, {
        url: parsed[0], withCredentials, readyState: readyStates.CONNECTING, lastEventId: "",
        reconnectionTime: defaultReconnectionTime, controller: null,
      });
      connect(this);
    }

    get url() { return state(this).url; }
    get withCredentials() { return state(this).withCredentials; }
    get readyState() { return state(this).readyState; }

    // https://html.spec.whatwg.org/multipage/server-sent-events.html#dom-eventsource-close
    close() {
      const source = state(this);
      source.controller?.abort();
      source.readyState = readyStates.CLOSED;
    }
  }

  for (const [name, value] of Object.entries(readyStates)) {
    Object.defineProperty(EventSource, name, { value, enumerable: true });
    Object.defineProperty(EventSource.prototype, name, { value, enumerable: true });
  }
  for (const type of ["open", "message", "error"]) {
    bindings.defineEventHandler(EventSource, type, (object) => sources.has(object));
  }
  Object.defineProperty(EventSource.prototype, Symbol.toStringTag, { value: "EventSource", configurable: true });

  bindings.expose("EventSource", EventSource);
})
