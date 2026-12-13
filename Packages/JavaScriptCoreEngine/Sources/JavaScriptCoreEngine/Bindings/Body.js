// The Body mixin of Request and Response, for bodies held whole: null, strings, buffer
// sources, Blob, FormData, and URLSearchParams. Stream bodies are not here yet.
// https://fetch.spec.whatwg.org/#body-mixin
(function (native, bindings) {
  "use strict";

  if (!native.hasHeaderRules()) return;

  const { utf8Decode, utf8Encode } = bindings;

  // "Extract a body": its bytes and the type it implies.
  // https://fetch.spec.whatwg.org/#concept-bodyinit-extract
  bindings.extractBody = function (object) {
    const blob = bindings.blobState(object);
    if (blob !== undefined) return { bytes: blob.bytes.slice(), type: blob.type === "" ? null : blob.type };
    const entries = bindings.formDataEntries(object);
    if (entries !== undefined) {
      const boundary = bindings.makeBoundary();
      return {
        bytes: bindings.encodeMultipart(entries, boundary),
        type: `multipart/form-data; boundary=${boundary}`,
      };
    }
    const tuples = bindings.urlSearchParamsList(object);
    if (tuples !== undefined) {
      return {
        bytes: utf8Encode(bindings.serializeURLEncoded(tuples)),
        type: "application/x-www-form-urlencoded;charset=UTF-8",
      };
    }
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

  // Each Request's or Response's Headers, whose Content-Type blob() and formData() read.
  const headersOf = new WeakMap();
  bindings.setBodyHeaders = (object, headers) => headersOf.set(object, headers);

  // https://fetch.spec.whatwg.org/#dom-body-formdata
  function formData(object, bytes) {
    const mimeType = bindings.extractMIMEType(headersOf.get(object));
    const essence = mimeType === null ? null : `${mimeType.type}/${mimeType.subtype}`;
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
    return bindings.makeBlob(bytes.slice(), mimeType === null ? "" : bindings.serializeMIMEType(mimeType));
  }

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
    blob() { return consume(this, (bytes) => blob(this, bytes)); }
    bytes() { return consume(this, (bytes) => bytes.slice()); }
    formData() { return consume(this, (bytes) => formData(this, bytes)); }
    json() { return consume(this, (bytes) => JSON.parse(utf8Decode(bytes))); }
    text() { return consume(this, utf8Decode); }
  }
  bindings.Body = Body;
})
