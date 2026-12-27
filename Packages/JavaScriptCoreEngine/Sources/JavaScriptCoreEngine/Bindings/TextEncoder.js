// TextEncoder, which only ever writes UTF-8: the page's text encodings'.
// https://encoding.spec.whatwg.org/#interface-textencoder
(function (native, bindings) {
  "use strict";

  if (!native.hasTextEncodings()) return;

  const encoders = new WeakSet();

  function check(encoder) {
    if (!encoders.has(encoder)) throw new TypeError("Illegal invocation");
  }

  class TextEncoder {
    constructor() {
      encoders.add(this);
    }

    get encoding() {
      check(this);
      return "utf-8";
    }

    encode(input = "") {
      check(this);
      return bindings.utf8Encode(bindings.usvString(input));
    }

    // https://encoding.spec.whatwg.org/#dom-textencoder-encodeinto
    encodeInto(source, destination) {
      check(this);
      if (arguments.length < 2) throw new TypeError("encodeInto needs a source and a destination");
      if (!(destination instanceof Uint8Array)) throw new TypeError("The destination must be a Uint8Array");
      // The whole source encoded once, then as many whole characters as fit: a lead byte
      // says how many bytes its character has, and four mean two UTF-16 code units.
      const bytes = bindings.utf8Encode(bindings.usvString(source));
      let read = 0;
      let written = 0;
      while (written < bytes.length) {
        const lead = bytes[written];
        const length = lead < 0x80 ? 1 : lead < 0xE0 ? 2 : lead < 0xF0 ? 3 : 4;
        if (written + length > destination.length) break;
        written += length;
        read += length === 4 ? 2 : 1;
      }
      // A detached destination has no room, and copying even nothing into it throws.
      if (written > 0) destination.set(bytes.subarray(0, written));
      return { read, written };
    }
  }
  Object.defineProperty(TextEncoder.prototype, Symbol.toStringTag, { value: "TextEncoder", configurable: true });

  bindings.expose("TextEncoder", TextEncoder);
})
