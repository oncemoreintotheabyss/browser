// Blob and File, their bytes held whole.
// https://w3c.github.io/FileAPI/#blob-section
(function (native, bindings) {
  "use strict";

  const blobs = new WeakMap();
  const chunkSize = 65536;
  const files = new WeakMap();

  function state(blob) {
    const found = blobs.get(blob);
    if (found === undefined) throw new TypeError("Illegal invocation");
    return found;
  }

  // A type is kept lowercased, or dropped when it has a character outside U+0020 to U+007E.
  function normalizedType(type) {
    return /^[\x20-\x7E]*$/.test(type) ? type.toLowerCase() : "";
  }

  // https://webidl.spec.whatwg.org/#es-sequence
  function sequence(value, what) {
    if ((typeof value !== "object" && typeof value !== "function") || value === null) {
      throw new TypeError(`${what} must be a sequence`);
    }
    const iterator = value[Symbol.iterator];
    if (typeof iterator !== "function") throw new TypeError(`${what} must be iterable`);
    return Array.from({ [Symbol.iterator]: () => iterator.call(value) });
  }

  // BlobPropertyBag, and FilePropertyBag's lastModified when `isFile`.
  function propertyBag(options, isFile) {
    if (options !== undefined && options !== null &&
        typeof options !== "object" && typeof options !== "function") {
      throw new TypeError("The options must be an object");
    }
    const bag = options ?? {};
    const endings = bag.endings === undefined ? "transparent" : `${bag.endings}`;
    if (endings !== "transparent" && endings !== "native") {
      throw new TypeError(`"${endings}" is not a valid endings`);
    }
    let lastModified;
    if (isFile && bag.lastModified !== undefined) lastModified = Math.trunc(Number(bag.lastModified)) || 0;
    const type = bag.type === undefined ? "" : `${bag.type}`;
    return { endings, lastModified, type: normalizedType(type) };
  }

  // https://w3c.github.io/FileAPI/#process-blob-parts
  function processParts(parts, endings) {
    const chunks = [];
    for (const part of parts) {
      if (blobs.has(part)) {
        chunks.push(blobs.get(part).bytes);
      } else if (part instanceof ArrayBuffer) {
        chunks.push(new Uint8Array(part.slice(0)));
      } else if (ArrayBuffer.isView(part)) {
        chunks.push(new Uint8Array(new Uint8Array(part.buffer, part.byteOffset, part.byteLength)));
      } else {
        let string = `${part}`;
        if (endings === "native") string = string.replace(/\r\n|\r/g, "\n");
        chunks.push(bindings.utf8Encode(string));
      }
    }
    return bindings.joinBytes(chunks);
  }

  bindings.joinBytes = function (chunks) {
    const length = chunks.reduce((total, chunk) => total + chunk.length, 0);
    const bytes = new Uint8Array(length);
    let offset = 0;
    for (const chunk of chunks) {
      bytes.set(chunk, offset);
      offset += chunk.length;
    }
    return bytes;
  };

  // Where a slice() argument lands in a blob of `size` bytes.
  function relative(value, size, fallback) {
    if (value === undefined) return fallback;
    const number = Math.trunc(Number(value)) || 0;
    return number < 0 ? Math.max(size + number, 0) : Math.min(number, size);
  }

  class Blob {
    constructor(blobParts = undefined, options = undefined) {
      const parts = blobParts === undefined ? [] : sequence(blobParts, "blobParts");
      const bag = propertyBag(options, false);
      blobs.set(this, { bytes: processParts(parts, bag.endings), type: bag.type });
    }

    get size() { return state(this).bytes.length; }
    get type() { return state(this).type; }

    // https://w3c.github.io/FileAPI/#dfn-slice
    slice(start = undefined, end = undefined, contentType = undefined) {
      const { bytes } = state(this);
      const from = relative(start, bytes.length, 0);
      const to = relative(end, bytes.length, bytes.length);
      const type = contentType === undefined ? "" : normalizedType(`${contentType}`);
      return bindings.makeBlob(bytes.slice(from, Math.max(to, from)), type);
    }

    // https://w3c.github.io/FileAPI/#blob-get-stream: a byte stream that hands out the bytes
    // in chunks as it is pulled.
    stream() {
      const { bytes } = state(this);
      let offset = 0;
      return new bindings.interfaces.ReadableStream({
        type: "bytes",
        pull(controller) {
          if (offset >= bytes.length) {
            controller.close();
            controller.byobRequest?.respond(0);
            return;
          }
          const chunk = bytes.slice(offset, offset + chunkSize);
          offset += chunk.length;
          controller.enqueue(chunk);
        },
      });
    }

    text() { return this.bytes().then(bindings.utf8Decode); }
    arrayBuffer() { return this.bytes().then((bytes) => bytes.buffer); }
    bytes() {
      try {
        return Promise.resolve(state(this).bytes.slice());
      } catch (error) {
        return Promise.reject(error);
      }
    }
  }
  Object.defineProperty(Blob.prototype, Symbol.toStringTag, { value: "Blob", configurable: true });

  class File extends Blob {
    constructor(fileBits, fileName, options = undefined) {
      if (arguments.length < 2) throw new TypeError("File needs bits and a name");
      const bits = sequence(fileBits, "fileBits");
      const name = `${fileName}`;
      const bag = propertyBag(options, true);
      super([], { type: bag.type });
      blobs.get(this).bytes = processParts(bits, bag.endings);
      files.set(this, { name, lastModified: bag.lastModified ?? Date.now() });
    }

    get name() { return fileState(this).name; }
    get lastModified() { return fileState(this).lastModified; }
    get webkitRelativePath() { fileState(this); return ""; }
  }
  Object.defineProperty(File.prototype, Symbol.toStringTag, { value: "File", configurable: true });

  function fileState(file) {
    const found = files.get(file);
    if (found === undefined) throw new TypeError("Illegal invocation");
    return found;
  }

  // A Blob or File made from bytes the bindings already have.
  bindings.makeBlob = function (bytes, type) {
    const blob = new Blob();
    blobs.set(blob, { bytes, type });
    return blob;
  };
  bindings.makeFile = function (bytes, name, type, lastModified = Date.now()) {
    const file = new File([], name, { lastModified });
    blobs.set(file, { bytes, type });
    return file;
  };
  bindings.blobState = (object) => blobs.get(object);
  bindings.fileState = (object) => files.get(object);

  bindings.expose("Blob", Blob);
  bindings.expose("File", File);
})
