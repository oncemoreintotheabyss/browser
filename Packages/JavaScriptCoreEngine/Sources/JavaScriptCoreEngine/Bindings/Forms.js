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

  // An entry list as the native functions take it, five strings an entry.
  function flattened(entries) {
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
    return flat;
  }

  // A FormData's entries encoded as multipart/form-data: the boundary and the bytes.
  bindings.encodeMultipart = function (entries) {
    requireForms();
    const [boundary, body] = native.encodeMultipart(flattened(entries));
    return { boundary, bytes: bindings.fromByteString(body) };
  };

  // What submitting a form with these entries posts in `encodingType`, its `enctype`: the
  // content type and the body, a byte string.
  // https://html.spec.whatwg.org/multipage/form-control-infrastructure.html#submit-body
  bindings.encodeSubmission = function (entries, encodingType) {
    requireForms();
    const [type, body] = native.encodeSubmission(flattened(entries), encodingType);
    return { type, body };
  };
})
