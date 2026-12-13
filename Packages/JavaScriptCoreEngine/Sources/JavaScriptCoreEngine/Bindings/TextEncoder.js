// TextEncoder, which only ever writes UTF-8. TextDecoder, which reads every encoding, is
// TextEncoding's to bind (#808).
// https://encoding.spec.whatwg.org/#interface-textencoder
(function (native, bindings) {
  "use strict";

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
      const string = bindings.usvString(source);
      let read = 0;
      let written = 0;
      for (const character of string) {
        const bytes = bindings.utf8Encode(character);
        if (written + bytes.length > destination.length) break;
        destination.set(bytes, written);
        written += bytes.length;
        read += character.length;
      }
      return { read, written };
    }
  }
  Object.defineProperty(TextEncoder.prototype, Symbol.toStringTag, { value: "TextEncoder", configurable: true });

  bindings.expose("TextEncoder", TextEncoder);
})
