// structuredClone(): StructuredSerialize and StructuredDeserialize in one pass, for the
// JavaScript values HTML lists and the serializable platform objects the bindings have
// (Blob, File, DOMException). Any other platform object, a function, a symbol, or a
// SharedArrayBuffer throws a DataCloneError DOMException, as does anything that cannot be
// told apart from an ordinary object without a brand check it lacks.
// https://html.spec.whatwg.org/multipage/structured-data.html#structured-cloning
(function (native, bindings) {
  "use strict";

  const getter = (prototype, name) => Object.getOwnPropertyDescriptor(prototype, name).get;
  const typedArrayPrototype = Object.getPrototypeOf(Uint8Array.prototype);
  const typedArrayName = getter(typedArrayPrototype, Symbol.toStringTag);
  const typedArrayBuffer = getter(typedArrayPrototype, "buffer");
  const typedArrayOffset = getter(typedArrayPrototype, "byteOffset");
  const typedArrayLength = getter(typedArrayPrototype, "length");
  const dataViewBuffer = getter(DataView.prototype, "buffer");
  const dataViewOffset = getter(DataView.prototype, "byteOffset");
  const dataViewLength = getter(DataView.prototype, "byteLength");
  const bufferLength = getter(ArrayBuffer.prototype, "byteLength");
  const bufferResizable = getter(ArrayBuffer.prototype, "resizable");
  const bufferMaximumLength = getter(ArrayBuffer.prototype, "maxByteLength");
  const sharedBufferLength =
    typeof SharedArrayBuffer === "function" ? getter(SharedArrayBuffer.prototype, "byteLength") : null;
  const regExpSource = getter(RegExp.prototype, "source");
  const regExpFlags = getter(RegExp.prototype, "flags");
  const mapSize = getter(Map.prototype, "size");
  const setSize = getter(Set.prototype, "size");
  const errorNames = ["Error", "EvalError", "RangeError", "ReferenceError", "SyntaxError", "TypeError", "URIError"];

  const DOMExceptionClass = bindings.makeDOMException("Error", "").constructor;

  function dataCloneError(what) {
    return bindings.makeDOMException("DataCloneError", `${what} could not be cloned.`);
  }

  // Whether calling `brandCheck` on `value` succeeds: the value has the internal slots it
  // reads.
  function has(brandCheck, value) {
    if (brandCheck === null) return false;
    try {
      brandCheck.call(value);
      return true;
    } catch {
      return false;
    }
  }

  function isError(value) {
    if (typeof Error.isError === "function") return Error.isError(value);
    return Object.prototype.toString.call(value) === "[object Error]";
  }

  // A platform object of an interface the bindings define, or nothing.
  function interfaceOf(value) {
    for (const [name, constructor] of Object.entries(bindings.interfaces)) {
      if (typeof constructor === "function" && value instanceof constructor) return name;
    }
    return null;
  }

  // https://html.spec.whatwg.org/multipage/structured-data.html#structuredserializeinternal
  function clone(value, memory) {
    if (typeof value === "symbol") throw dataCloneError("A symbol");
    if (value === null || (typeof value !== "object" && typeof value !== "function")) return value;
    if (memory.has(value)) return memory.get(value);
    if (typeof value === "function") throw dataCloneError("A function");
    return cloneObject(value, memory);
  }

  function cloneObject(value, memory) {
    const platform = clonePlatformObject(value, memory);
    if (platform !== null) return platform;
    const primitive = clonePrimitiveWrapper(value);
    if (primitive !== null) return remember(memory, value, primitive);
    if (has(Date.prototype.getTime, value)) {
      return remember(memory, value, new Date(Date.prototype.getTime.call(value)));
    }
    if (has(regExpSource, value)) {
      return remember(memory, value, new RegExp(regExpSource.call(value), regExpFlags.call(value)));
    }
    if (has(sharedBufferLength, value)) throw dataCloneError("A SharedArrayBuffer");
    if (has(bufferLength, value)) return cloneBuffer(value, memory);
    if (ArrayBuffer.isView(value)) return cloneView(value, memory);
    if (has(mapSize, value)) return cloneMap(value, memory);
    if (has(setSize, value)) return cloneSet(value, memory);
    if (isError(value)) return cloneError(value, memory);
    if (has(WeakMap.prototype.has, value) || has(WeakSet.prototype.has, value)) {
      throw dataCloneError("A weak collection");
    }
    if (Array.isArray(value)) {
      return copyProperties(value, remember(memory, value, new Array(value.length)), memory);
    }
    return copyProperties(value, remember(memory, value, {}), memory);
  }

  function remember(memory, value, copy) {
    memory.set(value, copy);
    return copy;
  }

  // Blob, File, and DOMException are serializable; every other platform object is not.
  function clonePlatformObject(value, memory) {
    if (value instanceof DOMExceptionClass) {
      return remember(memory, value, bindings.makeDOMException(value.name, value.message));
    }
    if (value === globalThis) throw dataCloneError("The Window object");
    const name = interfaceOf(value);
    if (name === null) return null;
    if (name === "File" || name === "Blob") {
      const blob = bindings.blobState(value);
      const file = bindings.fileState(value);
      const bytes = blob.bytes.slice();
      const copy = file === undefined
        ? bindings.makeBlob(bytes, blob.type)
        : bindings.makeFile(bytes, file.name, blob.type, file.lastModified);
      return remember(memory, value, copy);
    }
    throw dataCloneError(`A ${name} object`);
  }

  function clonePrimitiveWrapper(value) {
    if (has(Boolean.prototype.valueOf, value)) return new Boolean(Boolean.prototype.valueOf.call(value));
    if (has(Number.prototype.valueOf, value)) return new Number(Number.prototype.valueOf.call(value));
    if (has(String.prototype.valueOf, value)) return new String(String.prototype.valueOf.call(value));
    if (typeof BigInt === "function" && has(BigInt.prototype.valueOf, value)) {
      return Object(BigInt.prototype.valueOf.call(value));
    }
    return null;
  }

  function cloneBuffer(value, memory) {
    const length = bufferLength.call(value);
    const resizable = bufferResizable !== undefined && bufferResizable.call(value);
    const copy = resizable
      ? new ArrayBuffer(length, { maxByteLength: bufferMaximumLength.call(value) })
      : new ArrayBuffer(length);
    new Uint8Array(copy).set(new Uint8Array(value));
    return remember(memory, value, copy);
  }

  function cloneView(value, memory) {
    const name = typedArrayName.call(value);
    if (name === undefined) {
      const buffer = clone(dataViewBuffer.call(value), memory);
      const copy = new DataView(buffer, dataViewOffset.call(value), dataViewLength.call(value));
      return remember(memory, value, copy);
    }
    const buffer = clone(typedArrayBuffer.call(value), memory);
    const copy = new globalThis[name](buffer, typedArrayOffset.call(value), typedArrayLength.call(value));
    return remember(memory, value, copy);
  }

  function cloneMap(value, memory) {
    const copy = remember(memory, value, new Map());
    const entries = [...Map.prototype.entries.call(value)];
    for (const [key, entry] of entries) copy.set(clone(key, memory), clone(entry, memory));
    return copy;
  }

  function cloneSet(value, memory) {
    const copy = remember(memory, value, new Set());
    const values = [...Set.prototype.values.call(value)];
    for (const entry of values) copy.add(clone(entry, memory));
    return copy;
  }

  // https://html.spec.whatwg.org/multipage/structured-data.html#structuredserializeinternal
  // (the [[ErrorData]] steps)
  function cloneError(value, memory) {
    const name = `${value.name}`;
    const constructor = globalThis[errorNames.includes(name) ? name : "Error"];
    const messageDescriptor = Object.getOwnPropertyDescriptor(value, "message");
    const copy = messageDescriptor === undefined
      ? new constructor()
      : new constructor(`${value.message}`);
    return remember(memory, value, copy);
  }

  // Each own enumerable string-keyed property, in order.
  function copyProperties(value, copy, memory) {
    for (const key of Reflect.ownKeys(value)) {
      if (typeof key !== "string") continue;
      const descriptor = Object.getOwnPropertyDescriptor(value, key);
      if (descriptor === undefined || !descriptor.enumerable) continue;
      const entry = clone(value[key], memory);
      Object.defineProperty(copy, key, { value: entry, writable: true, enumerable: true, configurable: true });
    }
    return copy;
  }

  // https://html.spec.whatwg.org/multipage/structured-data.html#dom-structuredclone
  function structuredClone(value, options = undefined) {
    if (arguments.length < 1) throw new TypeError("structuredClone needs a value");
    if (options !== undefined && options !== null && typeof options === "object") {
      const transfer = options.transfer;
      if (transfer !== undefined && [...transfer].length > 0) {
        throw bindings.makeDOMException("DataCloneError", "Transferring is not supported.");
      }
    }
    return clone(value, new Map());
  }

  Object.defineProperty(globalThis, "structuredClone", {
    value: structuredClone, writable: true, enumerable: true, configurable: true,
  });
})
