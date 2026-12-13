// The Body mixin of Request and Response, for bodies held whole: null, strings, and buffer
// sources. Streams, Blob, FormData, and URLSearchParams bodies are not here yet.
// https://fetch.spec.whatwg.org/#body-mixin
(function (native, bindings) {
  "use strict";

  if (!native.hasHeaderRules()) return;

  // UTF-8 encode, lone surrogates as U+FFFD, as USVString conversion makes them.
  // https://encoding.spec.whatwg.org/#utf-8-encode
  function utf8Encode(string) {
    const bytes = [];
    for (let index = 0; index < string.length; index++) {
      let code = string.charCodeAt(index);
      if (code >= 0xD800 && code <= 0xDBFF && index + 1 < string.length) {
        const next = string.charCodeAt(index + 1);
        if (next >= 0xDC00 && next <= 0xDFFF) {
          code = 0x10000 + ((code - 0xD800) << 10) + (next - 0xDC00);
          index += 1;
        } else {
          code = 0xFFFD;
        }
      } else if (code >= 0xD800 && code <= 0xDFFF) {
        code = 0xFFFD;
      }
      if (code < 0x80) bytes.push(code);
      else if (code < 0x800) bytes.push(0xC0 | (code >> 6), 0x80 | (code & 0x3F));
      else if (code < 0x10000) {
        bytes.push(0xE0 | (code >> 12), 0x80 | ((code >> 6) & 0x3F), 0x80 | (code & 0x3F));
      } else {
        bytes.push(0xF0 | (code >> 18), 0x80 | ((code >> 12) & 0x3F),
          0x80 | ((code >> 6) & 0x3F), 0x80 | (code & 0x3F));
      }
    }
    return new Uint8Array(bytes);
  }

  // UTF-8 decode, without a leading byte order mark, errors as U+FFFD.
  // https://encoding.spec.whatwg.org/#utf-8-decode
  function utf8Decode(bytes) {
    let index = bytes.length >= 3 && bytes[0] === 0xEF && bytes[1] === 0xBB && bytes[2] === 0xBF ? 3 : 0;
    let output = "";
    while (index < bytes.length) {
      const first = bytes[index];
      let needed = 0;
      let code = 0;
      let lower = 0x80;
      let upper = 0xBF;
      if (first < 0x80) { output += String.fromCharCode(first); index += 1; continue; }
      if (first >= 0xC2 && first <= 0xDF) { needed = 1; code = first & 0x1F; }
      else if (first >= 0xE0 && first <= 0xEF) {
        needed = 2; code = first & 0xF;
        if (first === 0xE0) lower = 0xA0;
        if (first === 0xED) upper = 0x9F;
      } else if (first >= 0xF0 && first <= 0xF4) {
        needed = 3; code = first & 0x7;
        if (first === 0xF0) lower = 0x90;
        if (first === 0xF4) upper = 0x8F;
      } else { output += "�"; index += 1; continue; }
      let seen = 0;
      index += 1;
      while (seen < needed) {
        const byte = bytes[index];
        if (byte === undefined || byte < lower || byte > upper) break;
        lower = 0x80; upper = 0xBF;
        code = (code << 6) | (byte & 0x3F);
        seen += 1;
        index += 1;
      }
      output += seen < needed ? "�" : String.fromCodePoint(code);
    }
    return output;
  }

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
  bindings.utf8Encode = utf8Encode;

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
