// Parsing and serializing MIME types, and extracting one from a Content-Type header, for the
// Body mixin's blob() and formData().
// https://mimesniff.spec.whatwg.org/#understanding-mime-types
(function (native, bindings) {
  "use strict";

  const token = /^[!#$%&'*+\-.^_`|~0-9A-Za-z]+$/;
  const quotedStringToken = /^[\t\x20-\x7E\x80-\xFF]*$/;
  const whitespace = /^[\t\n\r ]+|[\t\n\r ]+$/g;

  // Collects an HTTP quoted string's value from `input` at `start`, which is a quote.
  // https://fetch.spec.whatwg.org/#collect-an-http-quoted-string
  function quotedString(input, start) {
    let value = "";
    let position = start + 1;
    while (position < input.length) {
      const character = input[position];
      position += 1;
      if (character === "\"") break;
      if (character === "\\") {
        if (position >= input.length) { value += "\\"; break; }
        value += input[position];
        position += 1;
      } else {
        value += character;
      }
    }
    return { value, position };
  }

  // https://mimesniff.spec.whatwg.org/#parse-a-mime-type
  function parse(input) {
    const string = input.replace(whitespace, "");
    const slash = string.indexOf("/");
    if (slash === -1) return null;
    const type = string.slice(0, slash);
    let position = string.indexOf(";", slash);
    if (position === -1) position = string.length;
    const subtype = string.slice(slash + 1, position).replace(/[\t\n\r ]+$/, "");
    if (!token.test(type) || !token.test(subtype)) return null;
    const parameters = new Map();
    while (position < string.length) {
      position += 1;
      while (/[\t\n\r ]/.test(string[position] ?? "")) position += 1;
      let end = position;
      while (end < string.length && string[end] !== ";" && string[end] !== "=") end += 1;
      const name = string.slice(position, end).toLowerCase();
      position = end;
      if (string[position] === ";") continue;
      if (position >= string.length) break;
      position += 1;
      let value;
      if (string[position] === "\"") {
        ({ value, position } = quotedString(string, position));
        while (position < string.length && string[position] !== ";") position += 1;
      } else {
        end = string.indexOf(";", position);
        if (end === -1) end = string.length;
        value = string.slice(position, end).replace(/[\t\n\r ]+$/, "");
        position = end;
        if (value === "") continue;
      }
      if (name !== "" && token.test(name) && quotedStringToken.test(value) && !parameters.has(name)) {
        parameters.set(name, value);
      }
    }
    return { type: type.toLowerCase(), subtype: subtype.toLowerCase(), parameters };
  }

  // https://mimesniff.spec.whatwg.org/#serialize-a-mime-type
  function serialize(mimeType) {
    let output = `${mimeType.type}/${mimeType.subtype}`;
    for (const [name, value] of mimeType.parameters) {
      const quoted = value === "" || !token.test(value);
      output += `;${name}=` + (quoted ? `"${value.replace(/(["\\])/g, "\\$1")}"` : value);
    }
    return output;
  }

  // Splits a header's combined value at commas outside quoted strings.
  // https://fetch.spec.whatwg.org/#header-value-get-decode-and-split
  function split(value) {
    const values = [];
    let position = 0;
    let current = "";
    while (position <= value.length) {
      const character = value[position];
      if (character === "\"") {
        const end = quotedString(value, position).position;
        current += value.slice(position, end);
        position = end;
      } else if (character === "," || character === undefined) {
        values.push(current.replace(/^[\t ]+|[\t ]+$/g, ""));
        current = "";
        position += 1;
      } else {
        current += character;
        position += 1;
      }
    }
    return values;
  }

  // The MIME type a header list's Content-Type gives, or null.
  // https://fetch.spec.whatwg.org/#concept-header-extract-mime-type
  bindings.extractMIMEType = function (headers) {
    const combined = headers.get("content-type");
    if (combined === null) return null;
    let charset = null;
    let essence = null;
    let mimeType = null;
    for (const value of split(combined)) {
      const parsed = parse(value);
      if (parsed === null || `${parsed.type}/${parsed.subtype}` === "*/*") continue;
      mimeType = parsed;
      const parsedEssence = `${parsed.type}/${parsed.subtype}`;
      if (parsedEssence !== essence) {
        charset = null;
        if (parsed.parameters.has("charset")) charset = parsed.parameters.get("charset");
        essence = parsedEssence;
      } else if (!parsed.parameters.has("charset") && charset !== null) {
        parsed.parameters.set("charset", charset);
      }
    }
    return mimeType;
  };
  bindings.serializeMIMEType = serialize;
})
