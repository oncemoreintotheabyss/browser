// The Body mixin of Request and Response, for bodies held whole: null, strings, and buffer
// sources. Streams, Blob, FormData, and URLSearchParams bodies are not here yet.
// https://fetch.spec.whatwg.org/#body-mixin
(function (native, bindings) {
  "use strict";

  if (!native.hasHeaderRules()) return;

  const { utf8Decode, utf8Encode } = bindings;

  // "Extract a body": its bytes and the type it implies.
  // https://fetch.spec.whatwg.org/#concept-bodyinit-extract
  bindings.extractBody = function (object) {
    if (object instanceof ArrayBuffer) {
      return { bytes: new Uint8Array(object.slice(0)), type: null };
    }
    if (ArrayBuffer.isView(object)) {
      const view = new Uint8Array(object.buffer, object.byteOffset, object.byteLength);
      return { bytes: new Uint8Array(view), type: null };
    }
    return { bytes: utf8Encode(`${object}`), type: "text/plain;charset=UTF-8" };
  };

  // Each Request's or Response's body: null, or its bytes, and whether it was read.
  const bodies = new WeakMap();
  bindings.setBody = (object, bytes) => bodies.set(object, { bytes, used: false });
  bindings.bodyOf = (object) => bodies.get(object);

  // https://fetch.spec.whatwg.org/#concept-body-consume-body
  function consume(object, convert) {
    const body = bodies.get(object);
    if (body === undefined) return Promise.reject(new TypeError("Illegal invocation"));
    if (body.used) return Promise.reject(new TypeError("Body has already been read"));
    if (body.bytes !== null) body.used = true;
    try {
      return Promise.resolve(convert(body.bytes ?? new Uint8Array(0)));
    } catch (error) {
      return Promise.reject(error);
    }
  }

  class Body {
    // Null for no body. A body is a ReadableStream, which the realm does not have yet, so a
    // body that is there reads as undefined: wrong either way a test checks it.
    get body() {
      const body = bodies.get(this);
      if (body === undefined) throw new TypeError("Illegal invocation");
      return body.bytes === null ? null : undefined;
    }
    get bodyUsed() {
      const body = bodies.get(this);
      if (body === undefined) throw new TypeError("Illegal invocation");
      return body.used;
    }
    arrayBuffer() { return consume(this, (bytes) => bytes.slice().buffer); }
    bytes() { return consume(this, (bytes) => bytes.slice()); }
    json() { return consume(this, (bytes) => JSON.parse(utf8Decode(bytes))); }
    text() { return consume(this, utf8Decode); }
  }
  bindings.Body = Body;
})
