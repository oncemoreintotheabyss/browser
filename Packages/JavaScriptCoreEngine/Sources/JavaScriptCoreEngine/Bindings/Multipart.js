// The multipart/form-data parser, for the Body mixin's formData(). The encoding is
// FormEncoding's, through the host (Forms.js).
// https://fetch.spec.whatwg.org/#multipart-form-data-parser
(function (native, bindings) {
  "use strict";

  const ascii = (string) => Uint8Array.from(string, (character) => character.charCodeAt(0));

  function startsWith(bytes, position, prefix) {
    if (position + prefix.length > bytes.length) return false;
    for (let index = 0; index < prefix.length; index++) {
      if (bytes[position + index] !== prefix[index]) return false;
    }
    return true;
  }

  function indexOf(bytes, sequence, from) {
    for (let position = from; position + sequence.length <= bytes.length; position++) {
      if (startsWith(bytes, position, sequence)) return position;
    }
    return -1;
  }

  const unescapeName = (string) =>
    string.replace(/%0A/g, "\n").replace(/%0D/g, "\r").replace(/%22/g, "\"");

  // A Content-Disposition's name and filename, null when it is not a form's: its parameters
  // may come in any order, quoted or not, with or without spaces around them, as servers
  // write them and shipping engines read them.
  // https://www.rfc-editor.org/rfc/rfc7578#section-4.2
  function parseDisposition(value) {
    const type = /^form-data(?=[\t ]*(?:;|$))/i.exec(value);
    if (type === null) return null;
    const found = { name: null, filename: null };
    const parameter = /[\t ]*;[\t ]*([^\t =;"]+)=(?:"([^"]*)"|([^\t ;"]*))/y;
    let position = type[0].length;
    for (;;) {
      parameter.lastIndex = position;
      const match = parameter.exec(value);
      if (match === null) break;
      position = parameter.lastIndex;
      const name = match[1].toLowerCase();
      if (name === "name" || name === "filename") found[name] ??= unescapeName(match[2] ?? match[3]);
    }
    return /^[\t ;]*$/.test(value.slice(position)) ? found : null;
  }

  // A part's headers: its name, filename, and content type. Null when malformed.
  // https://fetch.spec.whatwg.org/#parse-multipart-form-data-headers
  function parseHeaders(bytes, start) {
    const part = { name: null, filename: null, contentType: null, position: start };
    for (;;) {
      if (startsWith(bytes, part.position, ascii("\r\n"))) {
        part.position += 2;
        return part.name === null ? null : part;
      }
      const end = indexOf(bytes, ascii("\r\n"), part.position);
      if (end === -1) return null;
      const line = bindings.utf8DecodeWithoutBOM(bytes.subarray(part.position, end));
      part.position = end + 2;
      const colon = line.indexOf(":");
      if (colon <= 0) return null;
      const headerName = line.slice(0, colon).toLowerCase();
      const value = line.slice(colon + 1).replace(/^[\t ]+|[\t ]+$/g, "");
      if (headerName === "content-disposition") {
        const disposition = parseDisposition(value);
        if (disposition === null) return null;
        part.name = disposition.name;
        part.filename = disposition.filename;
      } else if (headerName === "content-type") {
        part.contentType = value;
      }
    }
  }

  // The entries a multipart/form-data body holds, or null when it is malformed.
  bindings.parseMultipart = function (bytes, boundary) {
    const delimiter = ascii(`--${boundary}`);
    const entries = [];
    let position = 0;
    for (;;) {
      if (!startsWith(bytes, position, delimiter)) return null;
      position += delimiter.length;
      if (startsWith(bytes, position, ascii("--"))) {
        const rest = bytes.length - position - 2;
        return rest === 0 || (rest === 2 && startsWith(bytes, position + 2, ascii("\r\n"))) ? entries : null;
      }
      // Transport padding.
      // https://www.rfc-editor.org/rfc/rfc2046#section-5.1.1
      while (bytes[position] === 0x20 || bytes[position] === 0x09) position++;
      if (!startsWith(bytes, position, ascii("\r\n"))) return null;
      const part = parseHeaders(bytes, position + 2);
      if (part === null) return null;
      const end = indexOf(bytes, ascii(`\r\n--${boundary}`), part.position);
      if (end === -1) return null;
      const body = bytes.slice(part.position, end);
      position = end + 2;
      if (part.filename === null) {
        entries.push([part.name, bindings.utf8DecodeWithoutBOM(body)]);
      } else {
        const type = part.contentType ?? "text/plain";
        entries.push([part.name, bindings.makeFile(body, part.filename, /^[\x20-\x7E]*$/.test(type) ? type : "")]);
      }
    }
  };
})
