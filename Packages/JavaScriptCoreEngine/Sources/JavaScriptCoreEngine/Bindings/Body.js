// The Body mixin of Request and Response, for bodies held whole: null, strings, buffer
// sources, Blob, FormData, and URLSearchParams, and for ReadableStream bodies.
// https://fetch.spec.whatwg.org/#body-mixin
(function (native, bindings) {
  "use strict";

  if (!native.hasHeaderRules()) return;

  const { utf8Decode, utf8Encode } = bindings;

  // "Extract a body": its bytes and the type it implies.
  // https://fetch.spec.whatwg.org/#concept-bodyinit-extract
  bindings.extractBody = function (object) {
    if (bindings.isReadableStream(object)) {
      if (bindings.isStreamDisturbed(object) || bindings.isStreamLocked(object)) {
        throw new TypeError("The stream is locked or has been read");
      }
      return { bytes: null, stream: object, type: null };
    }
    const blob = bindings.blobState(object);
    if (blob !== undefined) return { bytes: blob.bytes.slice(), type: blob.type === "" ? null : blob.type };
    const entries = bindings.formDataEntries(object);
    if (entries !== undefined) {
      const { boundary, bytes } = bindings.encodeMultipart(entries);
      return { bytes, type: `multipart/form-data; boundary=${boundary}` };
    }
    const tuples = bindings.urlSearchParamsList(object);
    if (tuples !== undefined) {
      return {
        bytes: utf8Encode(bindings.serializeURLEncoded(tuples)),
        type: "application/x-www-form-urlencoded;charset=UTF-8",
      };
    }
    if (bindings.isArrayBuffer(object)) {
      return { bytes: new Uint8Array(object.slice(0)), type: null };
    }
    if (ArrayBuffer.isView(object)) {
      const view = new Uint8Array(object.buffer, object.byteOffset, object.byteLength);
      return { bytes: new Uint8Array(view), type: null };
    }
    return { bytes: utf8Encode(`${object}`), type: "text/plain;charset=UTF-8" };
  };

  // Each Request's or Response's body: its bytes when they are known, its stream once there
  // is one, and whether it was read other than through the stream. A body made from a
  // ReadableStream has only the stream; a body of bytes gets a stream when a script asks.
  // Every realm of the agent shares them, each keeping the readers of its object's realm, so
  // one realm's methods read another's bodies into objects of the body's own realm.
  const bodies = bindings.sharedWeakMap("bodies");
  const readers = {};
  bindings.setBody = (object, bytes, stream = null) =>
    bodies.set(object, { bytes, stream, used: false, readers });
  bindings.bodyOf = (object) => bodies.get(object);

  // Marks a fetched response's body as aborted: reading it rejects with the reason from then
  // on, even once it was read, where the standard's second read finds it unusable. Shipping
  // engines do, and fetch/api/abort/general.any.js expects it.
  bindings.abortBody = (object, reason) => { bodies.get(object).aborted = { reason }; };

  const hasBody = (body) => body.bytes !== null || body.stream !== null;
  const isDisturbed = (body) => body.used || (body.stream !== null && bindings.isStreamDisturbed(body.stream));

  // https://fetch.spec.whatwg.org/#body-unusable
  bindings.isBodyUnusable = (body) =>
    hasBody(body) && (isDisturbed(body) || (body.stream !== null && bindings.isStreamLocked(body.stream)));

  // A body for another Request or Response: a tee of the stream, or a copy of the bytes.
  // https://fetch.spec.whatwg.org/#concept-body-clone
  bindings.cloneBody = function (from, to) {
    const body = bodies.get(from);
    if (body.stream === null) {
      bindings.setBody(to, body.bytes === null ? null : body.bytes.slice());
      return;
    }
    const [mine, theirs] = bindings.teeForClone(body.stream);
    body.stream = mine;
    bindings.setBody(to, body.bytes === null ? null : body.bytes.slice(), theirs);
  };

  // A new Request's body taken from its input's, which then counts as read.
  bindings.takeBody = function (from, to) {
    const body = bodies.get(from);
    const stream = body.stream === null ? null : bindings.proxyStream(body.stream);
    bindings.setBody(to, body.bytes, stream);
    body.used = true;
  };

  // Each Request's or Response's Headers, whose Content-Type blob() and formData() read.
  const headersOf = new WeakMap();
  bindings.setBodyHeaders = (object, headers) => headersOf.set(object, headers);

  // https://fetch.spec.whatwg.org/#dom-body-formdata
  function formData(object, bytes) {
    const mimeType = bindings.extractMIMEType(headersOf.get(object));
    const essence = mimeType === null ? null : mimeType.essence;
    if (essence === "multipart/form-data") {
      const boundary = mimeType.parameters.get("boundary");
      const entries = boundary === undefined ? null : bindings.parseMultipart(bytes, boundary);
      if (entries === null) throw new TypeError("The body is not valid multipart/form-data");
      return bindings.makeFormData(entries);
    }
    if (essence === "application/x-www-form-urlencoded") {
      return bindings.makeFormData(bindings.parseURLEncoded(bytes));
    }
    throw new TypeError("The body's Content-Type is not a form's");
  }

  function blob(object, bytes) {
    const mimeType = bindings.extractMIMEType(headersOf.get(object));
    return bindings.makeBlob(bytes.slice(), mimeType === null ? "" : mimeType.serialized);
  }

  // https://fetch.spec.whatwg.org/#concept-body-consume-body
  function consume(object, convert) {
    const body = bodies.get(object);
    if (body.aborted !== undefined) return Promise.reject(body.aborted.reason);
    if (bindings.isBodyUnusable(body)) return Promise.reject(new TypeError("Body has already been read"));
    if (!hasBody(body)) return Promise.resolve().then(() => convert(new Uint8Array(0)));
    if (body.stream !== null) {
      return new Promise((resolve, reject) => {
        bindings.readWholeStream(body.stream, (bytes) => {
          try {
            resolve(convert(bytes));
          } catch (error) {
            reject(error);
          }
        }, reject);
      });
    }
    body.used = true;
    return Promise.resolve().then(() => convert(body.bytes));
  }

  readers.arrayBuffer = (object) => consume(object, (bytes) => bytes.slice().buffer);
  readers.blob = (object) => consume(object, (bytes) => blob(object, bytes));
  readers.bytes = (object) => consume(object, (bytes) => bytes.slice());
  readers.formData = (object) => consume(object, (bytes) => formData(object, bytes));
  readers.json = (object) => consume(object, (bytes) => JSON.parse(utf8Decode(bytes)));
  readers.text = (object) => consume(object, utf8Decode);

  readers.body = function (object) {
    const body = bodies.get(object);
    if (!hasBody(body)) return null;
    if (body.stream === null) {
      body.stream = bindings.streamOfBytes(body.bytes);
      // Bytes already consumed leave the stream read, and locked to the reader that did.
      if (body.used) bindings.readWholeStream(body.stream, () => {}, () => {});
    }
    return body.stream;
  };

  // The body's stream decoded as UTF-8, whatever Content-Type says; a null body is an
  // empty stream, and the body stays unread. A proposal, which web-platform-tests'
  // fetch/api/body/textstream.any.js tests.
  readers.textStream = function (object) {
    const body = bodies.get(object);
    if (bindings.isBodyUnusable(body)) throw new TypeError("Body has already been read");
    if (!hasBody(body)) {
      return new bindings.interfaces.ReadableStream({
        __proto__: null,
        start(controller) { controller.close(); },
      });
    }
    const decoded = readers.body(object).pipeThrough(new bindings.interfaces.TextDecoderStream());
    body.used = true;
    return decoded;
  };

  function bodyOf(object) {
    const body = bodies.get(object);
    if (body === undefined) throw new TypeError("Illegal invocation");
    return body;
  }

  // A promise for what the reader `name` of the receiver's realm makes of its body.
  function read(object, name) {
    const body = bodies.get(object);
    if (body === undefined) return Promise.reject(new TypeError("Illegal invocation"));
    return body.readers[name](object);
  }

  class Body {
    get body() { return bodyOf(this).readers.body(this); }
    get bodyUsed() {
      const body = bodyOf(this);
      return hasBody(body) && isDisturbed(body);
    }
    arrayBuffer() { return read(this, "arrayBuffer"); }
    blob() { return read(this, "blob"); }
    bytes() { return read(this, "bytes"); }
    formData() { return read(this, "formData"); }
    json() { return read(this, "json"); }
    text() { return read(this, "text"); }
    textStream() { return bodyOf(this).readers.textStream(this); }
  }
  bindings.Body = Body;
})
