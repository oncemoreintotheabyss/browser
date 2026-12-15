// Bytes as they cross to native functions and back: a string with one code point per byte,
// U+0000 to U+00FF, as header values are.
(function (native, bindings) {
  "use strict";

  bindings.toByteString = function (bytes) {
    let text = "";
    for (let start = 0; start < bytes.length; start += 8192) {
      text += String.fromCharCode.apply(null, bytes.subarray(start, start + 8192));
    }
    return text;
  };

  bindings.fromByteString = function (text) {
    const bytes = new Uint8Array(text.length);
    for (let index = 0; index < text.length; index++) bytes[index] = text.charCodeAt(index);
    return bytes;
  };
})
