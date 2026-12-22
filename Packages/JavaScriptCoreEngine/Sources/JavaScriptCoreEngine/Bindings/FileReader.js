// FileReader, over a Blob's bytes, held whole: a read reaches them as one chunk.
// https://w3c.github.io/FileAPI/#APIASynch
(function (native, bindings) {
  "use strict";

  const readers = new WeakMap();
  const readyStates = { EMPTY: 0, LOADING: 1, DONE: 2 };

  function state(reader) {
    const found = readers.get(reader);
    if (found === undefined) throw new TypeError("Illegal invocation");
    return found;
  }

  // The tasks a read queues on the file reading task source; abort() removes them by
  // starting a new generation.
  function queueTask(reader, generation, steps) {
    setTimeout(() => {
      if (state(reader).generation === generation) steps();
    }, 0);
  }

  function fire(reader, type) {
    reader.dispatchEvent(bindings.trusted(new bindings.interfaces.ProgressEvent(type)));
  }

  // https://w3c.github.io/FileAPI/#encoding-determination: the label's encoding, else the
  // blob type's charset, else UTF-8, with a byte order mark overriding them all.
  function text(bytes, label, type) {
    const isEncoding = (name) => name !== undefined && native.makeTextDecoder(name, false, false) !== null;
    let fallback = "utf-8";
    if (isEncoding(label)) {
      fallback = label;
    } else if (native.hasMIMETypeParsing()) {
      const charset = bindings.extractMIMETypeFromValue(type)?.parameters.get("charset");
      if (isEncoding(charset)) fallback = charset;
    }
    return native.decodeWhole(bindings.toByteString(bytes), fallback);
  }

  // https://w3c.github.io/FileAPI/#packaging-data
  function packaged(bytes, kind, label, type) {
    switch (kind) {
      case "ArrayBuffer": return bytes.slice().buffer;
      case "BinaryString": return bindings.toByteString(bytes);
      case "DataURL": {
        const mimeType = type === "" ? "application/octet-stream" : type;
        return `data:${mimeType};base64,${native.forgivingBase64Encode(bindings.toByteString(bytes))}`;
      }
      default: return text(bytes, label, type);
    }
  }

  // https://w3c.github.io/FileAPI/#readOperation
  function read(object, blob, kind, label = undefined) {
    const reader = state(object);
    const blobState = bindings.blobState(blob);
    if (blobState === undefined) throw new TypeError("The argument is not a Blob");
    if (reader.readyState === readyStates.LOADING) {
      throw bindings.makeDOMException("InvalidStateError", "The FileReader is already reading");
    }
    reader.readyState = readyStates.LOADING;
    reader.result = null;
    reader.error = null;
    const generation = ++reader.generation;
    const { bytes, type } = blobState;
    queueTask(object, generation, () => fire(object, "loadstart"));
    if (bytes.length > 0) queueTask(object, generation, () => fire(object, "progress"));
    // A microtask checkpoint follows each listener, so a promise `load` resolves settles
    // before `loadend` fires.
    queueTask(object, generation, () => bindings.runTaskSteps((function* () {
      reader.readyState = readyStates.DONE;
      reader.result = packaged(bytes, kind, label, type);
      yield* bindings.dispatchSteps(object, bindings.trusted(new bindings.interfaces.ProgressEvent("load")));
      if (reader.readyState !== readyStates.LOADING) {
        yield* bindings.dispatchSteps(object, bindings.trusted(new bindings.interfaces.ProgressEvent("loadend")));
      }
    })()));
  }

  class FileReader extends bindings.interfaces.EventTarget {
    constructor() {
      super();
      readers.set(this, { readyState: readyStates.EMPTY, result: null, error: null, generation: 0 });
    }

    readAsArrayBuffer(blob) { read(this, blob, "ArrayBuffer"); }

    readAsBinaryString(blob) { read(this, blob, "BinaryString"); }

    readAsText(blob, encoding = undefined) {
      read(this, blob, "Text", encoding === undefined ? undefined : `${encoding}`);
    }

    readAsDataURL(blob) { read(this, blob, "DataURL"); }

    // https://w3c.github.io/FileAPI/#dfn-abort
    abort() {
      const reader = state(this);
      if (reader.readyState !== readyStates.LOADING) {
        reader.result = null;
        return;
      }
      reader.readyState = readyStates.DONE;
      reader.result = null;
      reader.generation += 1;
      fire(this, "abort");
      if (reader.readyState !== readyStates.LOADING) fire(this, "loadend");
    }

    get readyState() { return state(this).readyState; }

    get result() { return state(this).result; }

    get error() { return state(this).error; }
  }

  for (const [name, value] of Object.entries(readyStates)) {
    Object.defineProperty(FileReader, name, { value, enumerable: true });
    Object.defineProperty(FileReader.prototype, name, { value, enumerable: true });
  }
  for (const type of ["loadstart", "progress", "load", "abort", "error", "loadend"]) {
    bindings.defineEventHandler(FileReader, type, (object) => readers.has(object));
  }
  Object.defineProperty(FileReader.prototype, Symbol.toStringTag, { value: "FileReader", configurable: true });

  bindings.expose("FileReader", FileReader);
})
