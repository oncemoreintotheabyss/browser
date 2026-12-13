// The multipart/form-data encoding of a FormData's entries, and its parser, for the Body
// mixin.
// https://html.spec.whatwg.org/multipage/form-control-infrastructure.html#multipart-form-data
// https://fetch.spec.whatwg.org/#multipart-form-data-parser
(function (native, bindings) {
  "use strict";

  const ascii = (string) => Uint8Array.from(string, (character) => character.charCodeAt(0));

  // Line breaks as CR LF, as the encoding sends a name or a string value.
  const crlf = (string) => string.replace(/\r\n|\r|\n/g, "\r\n");
  const escapeName = (string) =>
    string.replace(/\n/g, "%0A").replace(/\r/g, "%0D").replace(/"/g, "%22");

  // A boundary: ASCII alphanumerics after a fixed prefix, as browsers make them.
  bindings.makeBoundary = function () {
    let boundary = "----formdata-abyss-";
    for (let index = 0; index < 16; index++) {
      boundary += Math.floor(Math.random() * 36).toString(36);
    }
    return boundary;
  };

  // https://html.spec.whatwg.org/multipage/form-control-infrastructure.html#multipart/form-data-encoding-algorithm
  bindings.encodeMultipart = function (entries, boundary) {
    const chunks = [];
    for (const [name, value] of entries) {
      let head = `--${boundary}\r\nContent-Disposition: form-data; name="${escapeName(crlf(name))}"`;
      const file = bindings.fileState(value);
      let body;
      if (file === undefined) {
        head += "\r\n\r\n";
        body = bindings.utf8Encode(crlf(value));
      } else {
        const { bytes, type } = bindings.blobState(value);
        head += `; filename="${escapeName(file.name)}"\r\n`;
        head += `Content-Type: ${type === "" ? "application/octet-stream" : type}\r\n\r\n`;
        body = bytes;
      }
      chunks.push(bindings.utf8Encode(head), body, ascii("\r\n"));
    }
    chunks.push(ascii(`--${boundary}--\r\n`));
    return bindings.joinBytes(chunks);
  };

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
        const match = /^form-data; name="([^"]*)"(?:; filename="([^"]*)")?$/.exec(value);
        if (match === null) return null;
        part.name = unescapeName(match[1]);
        part.filename = match[2] === undefined ? null : unescapeName(match[2]);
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
