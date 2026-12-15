// TextDecoder, over the page's decoders: each one is the page's, kept with its state between
// streaming calls, so every encoding is decoded by one implementation.
// https://encoding.spec.whatwg.org/#interface-textdecoder
(function (native, bindings) {
  "use strict";

  if (!native.hasTextEncodings()) return;

  const decoders = new WeakMap();

  function state(decoder) {
    const found = decoders.get(decoder);
    if (found === undefined) throw new TypeError("Illegal invocation");
    return found;
  }

  // A dictionary argument: undefined and null are empty.
  // https://webidl.spec.whatwg.org/#es-dictionary
  function dictionary(value) {
    if (value === undefined || value === null) return {};
    if (typeof value !== "object" && typeof value !== "function") {
      throw new TypeError("Options must be an object");
    }
    return value;
  }

  // The bytes of an AllowSharedBufferSource, copied.
  // https://webidl.spec.whatwg.org/#AllowSharedBufferSource
  function bufferSourceBytes(input) {
    if (ArrayBuffer.isView(input)) {
      return new Uint8Array(input.buffer, input.byteOffset, input.byteLength).slice();
    }
    const tag = Object.prototype.toString.call(input);
    if (tag === "[object ArrayBuffer]" || tag === "[object SharedArrayBuffer]") {
      return new Uint8Array(input).slice();
    }
    throw new TypeError("The input must be an ArrayBuffer or a view of one");
  }

  class TextDecoder {
    constructor(label = "utf-8", options = undefined) {
      const name = `${label}`;
      const settings = dictionary(options);
      const fatal = Boolean(settings.fatal);
      const ignoreBOM = Boolean(settings.ignoreBOM);
      const decoder = native.makeTextDecoder(name, fatal, ignoreBOM);
      if (decoder === null) throw new RangeError(`The encoding label "${name}" is not supported`);
      decoders.set(this, { decoder, encoding: native.textDecoderEncoding(decoder), fatal, ignoreBOM });
    }

    get encoding() { return state(this).encoding; }

    get fatal() { return state(this).fatal; }

    get ignoreBOM() { return state(this).ignoreBOM; }

    // https://encoding.spec.whatwg.org/#dom-textdecoder-decode
    decode(input = undefined, options = undefined) {
      const { decoder } = state(this);
      const bytes = input === undefined ? new Uint8Array(0) : bufferSourceBytes(input);
      const stream = Boolean(dictionary(options).stream);
      const text = native.decodeText(decoder, bindings.toByteString(bytes), stream);
      if (text === null) throw new TypeError("The encoded data is not valid");
      return text;
    }
  }
  Object.defineProperty(TextDecoder.prototype, Symbol.toStringTag, { value: "TextDecoder", configurable: true });

  bindings.expose("TextDecoder", TextDecoder);
})
