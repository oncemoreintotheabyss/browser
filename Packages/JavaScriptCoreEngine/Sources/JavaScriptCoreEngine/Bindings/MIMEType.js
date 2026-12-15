// The MIME type of a body's Content-Type, for the Body mixin's blob() and formData(): Fetch's
// "extract a MIME type" comes through the host, from the package that owns MIME types.
// https://fetch.spec.whatwg.org/#concept-header-extract-mime-type
(function (native, bindings) {
  "use strict";

  // The MIME type a combined Content-Type value gives, as its essence, its serialization,
  // and its parameters by name, or null.
  bindings.extractMIMETypeFromValue = function (combined) {
    if (!native.hasMIMETypeParsing()) throw new TypeError("This realm cannot parse MIME types");
    const fields = native.extractMIMEType(combined);
    if (fields.length === 0) return null;
    const parameters = new Map();
    for (let index = 2; index + 1 < fields.length; index += 2) parameters.set(fields[index], fields[index + 1]);
    return { essence: fields[0], serialized: fields[1], parameters };
  };

  // The MIME type a header list's Content-Type gives, or null.
  bindings.extractMIMEType = function (headers) {
    if (!native.hasMIMETypeParsing()) throw new TypeError("This realm cannot parse MIME types");
    const combined = headers.get("content-type");
    if (combined === null) return null;
    return bindings.extractMIMETypeFromValue(combined);
  };
})
