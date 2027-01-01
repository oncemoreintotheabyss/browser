// TextDecoderStream, a TransformStream whose chunks a TextDecoder of its own decodes as a
// stream, so the page's decoder keeps a character split across chunks. Defined only when the
// page has text encodings.
// https://encoding.spec.whatwg.org/#interface-textdecoderstream
(function (native, bindings) {
  "use strict";

  const { TextDecoder, TransformStream } = bindings.interfaces;
  if (TextDecoder === undefined || TransformStream === undefined) return;

  const streams = new WeakMap();

  function state(stream) {
    const found = streams.get(stream);
    if (found === undefined) throw new TypeError("Illegal invocation");
    return found;
  }

  class TextDecoderStream {
    constructor(label = "utf-8", options = undefined) {
      const decoder = new TextDecoder(label, options);
      const transform = new TransformStream({
        __proto__: null,
        // https://encoding.spec.whatwg.org/#decode-and-enqueue-a-chunk
        transform(chunk, controller) {
          // decode() reads undefined as no input; a chunk must be a buffer source.
          if (chunk === undefined) throw new TypeError("The chunk must be an ArrayBuffer or a view of one");
          const text = decoder.decode(chunk, { stream: true });
          if (text !== "") controller.enqueue(text);
        },
        // https://encoding.spec.whatwg.org/#flush-and-enqueue
        flush(controller) {
          const text = decoder.decode();
          if (text !== "") controller.enqueue(text);
        },
      });
      streams.set(this, { decoder, transform });
    }

    get encoding() { return state(this).decoder.encoding; }

    get fatal() { return state(this).decoder.fatal; }

    get ignoreBOM() { return state(this).decoder.ignoreBOM; }

    get readable() { return state(this).transform.readable; }

    get writable() { return state(this).transform.writable; }
  }
  Object.defineProperty(TextDecoderStream.prototype, Symbol.toStringTag, { value: "TextDecoderStream", configurable: true });

  bindings.expose("TextDecoderStream", TextDecoderStream);
})
