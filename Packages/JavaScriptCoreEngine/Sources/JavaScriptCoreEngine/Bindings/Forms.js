// The page's form encodings, for URLSearchParams and the Body mixin: the
// application/x-www-form-urlencoded parser and serializer and the multipart/form-data
// encoding come through the host, from the package that owns them.
// https://url.spec.whatwg.org/#concept-urlencoded
// https://html.spec.whatwg.org/multipage/form-control-infrastructure.html#multipart/form-data-encoding-algorithm
(function (native, bindings) {
  "use strict";

  function requireForms() {
    if (!native.hasFormEncoding()) throw new TypeError("This realm has no form encodings");
  }

  // https://url.spec.whatwg.org/#concept-urlencoded-parser
  bindings.parseURLEncoded = function (bytes) {
    requireForms();
    const flat = native.parseURLEncoded(bindings.toByteString(bytes));
    const tuples = [];
    for (let index = 0; index + 1 < flat.length; index += 2) tuples.push([flat[index], flat[index + 1]]);
    return tuples;
  };

  // https://url.spec.whatwg.org/#concept-urlencoded-serializer
  bindings.serializeURLEncoded = function (tuples) {
    requireForms();
    return native.serializeURLEncoded(tuples.flat());
  };

  // A FormData's entries encoded as multipart/form-data: the boundary and the bytes.
  bindings.encodeMultipart = function (entries) {
    requireForms();
    const flat = [];
    for (const [name, value] of entries) {
      const file = bindings.fileState(value);
      if (file === undefined) {
        flat.push(name, "string", value, "", "");
      } else {
        const { bytes, type } = bindings.blobState(value);
        flat.push(name, "file", file.name, type, bindings.toByteString(bytes));
      }
    }
    const [boundary, body] = native.encodeMultipart(flat);
    return { boundary, bytes: bindings.fromByteString(body) };
  };
})
