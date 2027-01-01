// TextEncoderStream, a TransformStream whose string chunks become UTF-8 bytes, holding a
// high surrogate that ends a chunk until the next one says whether it starts a pair.
// Defined only when the page has text encodings.
// https://encoding.spec.whatwg.org/#interface-textencoderstream
(function (native, bindings) {
  "use strict";

  const { TextEncoder, TransformStream } = bindings.interfaces;
  if (TextEncoder === undefined || TransformStream === undefined) return;

  const streams = new WeakMap();

  function state(stream) {
    const found = streams.get(stream);
    if (found === undefined) throw new TypeError("Illegal invocation");
    return found;
  }

  const isHighSurrogate = (unit) => unit >= 0xD800 && unit <= 0xDBFF;

  class TextEncoderStream {
    constructor() {
      let pendingHighSurrogate = "";
      const transform = new TransformStream({
        __proto__: null,
        // https://encoding.spec.whatwg.org/#encode-and-enqueue-a-chunk
        transform(chunk, controller) {
          let input = pendingHighSurrogate + `${chunk}`;
          pendingHighSurrogate = "";
          if (input !== "" && isHighSurrogate(input.charCodeAt(input.length - 1))) {
            pendingHighSurrogate = input.slice(-1);
            input = input.slice(0, -1);
          }
          if (input !== "") controller.enqueue(bindings.utf8Encode(bindings.usvString(input)));
        },
        // https://encoding.spec.whatwg.org/#encode-and-flush
        flush(controller) {
          if (pendingHighSurrogate !== "") controller.enqueue(new Uint8Array([0xEF, 0xBF, 0xBD]));
        },
      });
      streams.set(this, { transform });
    }

    get encoding() {
      state(this);
      return "utf-8";
    }

    get readable() { return state(this).transform.readable; }

    get writable() { return state(this).transform.writable; }
  }
  Object.defineProperty(TextEncoderStream.prototype, Symbol.toStringTag, { value: "TextEncoderStream", configurable: true });

  bindings.expose("TextEncoderStream", TextEncoderStream);
})
