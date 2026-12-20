// UTF-8 encode and decode, for the interfaces that turn strings into bytes and back: the
// page's text encodings', so that UTF-8 has one implementation. Without them, every use
// throws a TypeError.
// https://encoding.spec.whatwg.org/#utf-8
(function (native, bindings) {
  "use strict";

  if (!native.hasTextEncodings()) {
    const missing = () => {
      throw new TypeError("This page has no text encodings");
    };
    bindings.utf8Encode = missing;
    bindings.utf8Decode = missing;
    bindings.utf8DecodeWithoutBOM = missing;
    return;
  }

  // https://encoding.spec.whatwg.org/#utf-8-encode
  bindings.utf8Encode = (string) =>
    bindings.fromByteString(native.utf8Encode(string.toWellFormed()));

  // "UTF-8 decode" is a TextDecoder's, which removes a byte order mark unless it ignores
  // it; "UTF-8 decode without BOM" one that ignores it.
  // https://encoding.spec.whatwg.org/#utf-8-decode
  const decodeWith = (ignoreBOM) => (bytes) => {
    const decoder = native.makeTextDecoder("utf-8", false, ignoreBOM);
    return native.decodeText(decoder, bindings.toByteString(bytes), false);
  };
  bindings.utf8Decode = decodeWith(false);
  bindings.utf8DecodeWithoutBOM = decodeWith(true);
})
