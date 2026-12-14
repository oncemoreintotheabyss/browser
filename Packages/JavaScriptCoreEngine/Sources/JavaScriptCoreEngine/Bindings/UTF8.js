// UTF-8 encode and decode, for the interfaces that turn strings into bytes and back.
// https://encoding.spec.whatwg.org/#utf-8
(function (native, bindings) {
  "use strict";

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
    const hasBOM = bytes.length >= 3 && bytes[0] === 0xEF && bytes[1] === 0xBB && bytes[2] === 0xBF;
    return utf8DecodeWithoutBOM(hasBOM ? bytes.subarray(3) : bytes);
  }

  // UTF-8 decode that keeps a leading byte order mark as U+FEFF.
  // https://encoding.spec.whatwg.org/#utf-8-decode-without-bom
  function utf8DecodeWithoutBOM(bytes) {
    let index = 0;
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

  bindings.utf8Encode = utf8Encode;
  bindings.utf8Decode = utf8Decode;
  bindings.utf8DecodeWithoutBOM = utf8DecodeWithoutBOM;

  // With the page's text encodings, UTF-8 is theirs, and the copies above are not used.
  if (!native.hasTextEncodings()) return;

  bindings.utf8Encode = (string) =>
    bindings.fromByteString(native.utf8Encode(string.toWellFormed()));

  // "UTF-8 decode" is a TextDecoder's, which removes a byte order mark unless it ignores
  // it; "UTF-8 decode without BOM" one that ignores it.
  const decodeWith = (ignoreBOM) => (bytes) => {
    const decoder = native.makeTextDecoder("utf-8", false, ignoreBOM);
    return native.decodeText(decoder, bindings.toByteString(bytes), false);
  };
  bindings.utf8Decode = decodeWith(false);
  bindings.utf8DecodeWithoutBOM = decodeWith(true);
})
