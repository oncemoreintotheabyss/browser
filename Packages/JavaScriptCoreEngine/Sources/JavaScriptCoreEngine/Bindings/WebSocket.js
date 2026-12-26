// WebSocket, over the page's WebSocket connections (`native.connectWebSocket`), which tell
// it what happens in tasks of their own. Without the page's network every connection fails,
// and without its URL parser every URL is a SyntaxError.
// https://websockets.spec.whatwg.org/#the-websocket-interface
(function (native, bindings) {
  "use strict";

  const sockets = new WeakMap();
  const readyStates = { CONNECTING: 0, OPEN: 1, CLOSING: 2, CLOSED: 3 };
  // The characters of a token, which a subprotocol must be.
  // https://httpwg.org/specs/rfc9110.html#tokens
  const token = /^[!#$%&'*+\-.^_`|~0-9A-Za-z]+$/;

  function state(socket) {
    const found = sockets.get(socket);
    if (found === undefined) throw new TypeError("Illegal invocation");
    return found;
  }

  const syntaxError = (message) => bindings.makeDOMException("SyntaxError", message);

  // A URL's attributes from the flat list of names and values the native functions answer;
  // null when they answer nothing.
  function attributesOf(list) {
    if (list.length === 0) return null;
    const attributes = {};
    for (let index = 0; index < list.length; index += 2) attributes[list[index]] = list[index + 1];
    return attributes;
  }

  // The URL record the constructor connects to: parsed against the document's base URL,
  // http and https becoming ws and wss.
  function socketURL(url) {
    let record = attributesOf(native.parseURLRecord(url, native.documentBaseURL()));
    if (record === null) throw syntaxError(`"${url}" is not a valid URL`);
    if (record.protocol === "http:") record = attributesOf(native.setURLAttribute(record.href, "protocol", "ws:"));
    else if (record.protocol === "https:") record = attributesOf(native.setURLAttribute(record.href, "protocol", "wss:"));
    if (record.protocol !== "ws:" && record.protocol !== "wss:") {
      throw syntaxError(`"${url}" is not a WebSocket URL`);
    }
    if (record.href.includes("#")) throw syntaxError(`"${url}" has a fragment`);
    return record;
  }

  function subprotocols(protocols) {
    const list = typeof protocols === "string" ? [protocols] : Array.from(protocols, bindings.usvString);
    const seen = new Set();
    for (const name of list) {
      if (!token.test(name) || seen.has(name)) throw syntaxError(`"${name}" is not a valid subprotocol`);
      seen.add(name);
    }
    return list;
  }

  function fire(socket, event) {
    socket.dispatchEvent(bindings.trusted(event));
  }

  // What the connection says, in a task of its own.
  // https://websockets.spec.whatwg.org/#feedback-from-the-protocol
  function listen(socket, kind, ...values) {
    const found = state(socket);
    switch (kind) {
      case "violations": bindings.fireViolations(values[0]); break;
      case "fail": found.failed = true; break;
      case "open": opened(socket, values[0], values[1]); break;
      case "close": closed(socket, values[0], values[1], values[2]); break;
      default: received(socket, kind, values[0]); break;
    }
  }

  function opened(socket, protocol, extensions) {
    const found = state(socket);
    found.readyState = readyStates.OPEN;
    found.protocol = protocol;
    found.extensions = extensions;
    fire(socket, new bindings.interfaces.Event("open"));
  }

  function received(socket, kind, data) {
    const found = state(socket);
    if (found.readyState !== readyStates.OPEN) return;
    let value = data;
    if (kind === "binary") {
      const bytes = bindings.fromByteString(data);
      value = found.binaryType === "arraybuffer" ? bytes.buffer : bindings.makeBlob(bytes, "");
    }
    const origin = found.url.origin;
    fire(socket, new bindings.interfaces.MessageEvent("message", { data: value, origin }));
  }

  // https://websockets.spec.whatwg.org/#closeWebSocket
  function closed(socket, code, reason, wasClean) {
    const found = state(socket);
    found.readyState = readyStates.CLOSED;
    if (found.failed) fire(socket, new bindings.interfaces.Event("error"));
    fire(socket, new bindings.interfaces.CloseEvent("close", { wasClean, code, reason }));
  }

  // The bytes `send()` sends of a Blob, an ArrayBuffer, or a view.
  function bytesOf(data) {
    if (data instanceof bindings.interfaces.Blob) return bindings.blobState(data).bytes;
    if (data instanceof ArrayBuffer) return new Uint8Array(data);
    if (ArrayBuffer.isView(data)) return new Uint8Array(data.buffer, data.byteOffset, data.byteLength);
    return null;
  }

  class WebSocket extends bindings.interfaces.EventTarget {
    // https://websockets.spec.whatwg.org/#dom-websocket-websocket
    constructor(url, protocols = []) {
      if (arguments.length === 0) throw new TypeError("WebSocket needs a URL");
      super();
      const record = socketURL(bindings.usvString(url));
      const names = subprotocols(protocols);
      const found = {
        url: record, readyState: readyStates.CONNECTING, protocol: "", extensions: "",
        binaryType: "blob", bufferedAmount: 0, failed: false, id: undefined,
      };
      sockets.set(this, found);
      const listener = (kind, ...values) => listen(this, kind, ...values);
      found.id = native.connectWebSocket(record.href, names, listener);
      if (found.id === undefined) {
        const queueTask = bindings.queueTask ?? ((steps) => steps());
        queueTask(() => {
          listen(this, "fail");
          listen(this, "close", 1006, "", false);
        });
      }
    }

    get url() { return state(this).url.href; }
    get readyState() { return state(this).readyState; }
    get bufferedAmount() { return state(this).bufferedAmount; }
    get extensions() { return state(this).extensions; }
    get protocol() { return state(this).protocol; }
    get binaryType() { return state(this).binaryType; }
    set binaryType(value) {
      const type = `${value}`;
      if (type === "blob" || type === "arraybuffer") state(this).binaryType = type;
    }

    // https://websockets.spec.whatwg.org/#dom-websocket-close
    close(code = undefined, reason = undefined) {
      const found = state(this);
      // [Clamp] unsigned short
      const number = code === undefined ? null : Math.min(Math.max(Math.round(Number(code)) || 0, 0), 0xFFFF);
      if (number !== null && number !== 1000 && (number < 3000 || number > 4999)) {
        throw bindings.makeDOMException("InvalidAccessError", `${number} is not a close code a script may use`);
      }
      const reasonText = reason === undefined ? "" : bindings.usvString(reason);
      if (reason !== undefined && bindings.utf8Encode(reasonText).length > 123) {
        throw syntaxError("The reason is longer than 123 bytes");
      }
      if (found.readyState === readyStates.CLOSING || found.readyState === readyStates.CLOSED) return;
      found.readyState = readyStates.CLOSING;
      if (found.id === undefined) return;
      const closeCode = number ?? (reason === undefined ? null : 1000);
      native.closeWebSocket(found.id, closeCode, reasonText);
    }

    // https://websockets.spec.whatwg.org/#dom-websocket-send
    send(data) {
      if (arguments.length === 0) throw new TypeError("send needs data");
      const found = state(this);
      if (found.readyState === readyStates.CONNECTING) {
        throw bindings.makeDOMException("InvalidStateError", "The connection is not established yet");
      }
      const bytes = bytesOf(data);
      const text = bytes === null ? bindings.usvString(data) : null;
      if (found.readyState !== readyStates.OPEN) {
        found.bufferedAmount += bytes === null ? bindings.utf8Encode(text).length : bytes.length;
        return;
      }
      if (bytes === null) native.sendWebSocket(found.id, "text", text);
      else native.sendWebSocket(found.id, "binary", bindings.toByteString(bytes));
    }
  }

  for (const [name, value] of Object.entries(readyStates)) {
    Object.defineProperty(WebSocket, name, { value, enumerable: true });
    Object.defineProperty(WebSocket.prototype, name, { value, enumerable: true });
  }
  for (const type of ["open", "error", "close", "message"]) {
    bindings.defineEventHandler(WebSocket, type, (object) => sockets.has(object));
  }
  Object.defineProperty(WebSocket.prototype, Symbol.toStringTag, { value: "WebSocket", configurable: true });

  bindings.expose("WebSocket", WebSocket);
})
