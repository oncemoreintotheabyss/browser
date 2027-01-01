// structuredClone(): StructuredSerialize and StructuredDeserialize in one pass, for the
// JavaScript values HTML lists and the serializable platform objects the bindings have
// (Blob, File, FileList, DOMException). Any other platform object, a function, a symbol, or a
// SharedArrayBuffer throws a DataCloneError DOMException, as does anything that cannot be
// told apart from an ordinary object without a brand check it lacks. An ArrayBuffer in the
// transfer list is detached once the clone has a copy of it, and a MessagePort in it hands
// its entanglement to a new port of this realm (MessageChannel.js).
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
  const bufferDetached = getter(ArrayBuffer.prototype, "detached");
  const bufferTransfer = ArrayBuffer.prototype.transfer;
  const sharedBufferLength =
    typeof SharedArrayBuffer === "function" ? getter(SharedArrayBuffer.prototype, "byteLength") : null;
  const regExpSource = getter(RegExp.prototype, "source");
  const regExpFlags = getter(RegExp.prototype, "flags");
  const mapSize = getter(Map.prototype, "size");
  const setSize = getter(Set.prototype, "size");
  const errorNames = ["Error", "EvalError", "RangeError", "ReferenceError", "SyntaxError", "TypeError", "URIError"];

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

  // Blob, File, FileList, and DOMException are serializable; every other platform object is
  // not. The object may be another window's, so each is told by the records every realm
  // shares, never by this realm's classes.
  function clonePlatformObject(value, memory) {
    const exception = bindings.domExceptionState(value);
    if (exception !== undefined) {
      return remember(memory, value, bindings.makeDOMException(exception.name, exception.message));
    }
    if (bindings.isWindow(value)) throw dataCloneError("The Window object");
    if (bindings.isMessagePort?.(value)) throw dataCloneError("A MessagePort that is not transferred");
    const blob = bindings.blobState?.(value);
    if (blob !== undefined) return remember(memory, value, cloneBlob(blob, bindings.fileState(value)));
    const files = bindings.filesOfList?.(value);
    if (files !== undefined) {
      return remember(memory, value, bindings.makeFileList(files.map((file) => clone(file, memory))));
    }
    const name = bindings.interfaceName(value);
    if (name === null) return null;
    throw dataCloneError(`A ${name} object`);
  }

  function cloneBlob(blob, file) {
    const bytes = blob.bytes.slice();
    if (file === undefined) return bindings.makeBlob(bytes, blob.type);
    return bindings.makeFile(bytes, file.name, blob.type, file.lastModified);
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
  // (the [[ErrorData]] steps): a message that is not a data property of the error's own is
  // left out.
  function cloneError(value, memory) {
    const name = `${value.name}`;
    const constructor = globalThis[errorNames.includes(name) ? name : "Error"];
    const messageDescriptor = Object.getOwnPropertyDescriptor(value, "message");
    const copy = messageDescriptor !== undefined && "value" in messageDescriptor
      ? new constructor(`${messageDescriptor.value}`)
      : new constructor();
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

  // The options' transfer list: a sequence<object>.
  // https://html.spec.whatwg.org/multipage/structured-data.html#structuredserializeoptions
  function transferList(options) {
    if (options === undefined || options === null) return [];
    if (typeof options !== "object" && typeof options !== "function") {
      throw new TypeError("The options must be an object");
    }
    const transfer = options.transfer;
    if (transfer === undefined) return [];
    if (typeof transfer !== "object" && typeof transfer !== "function") {
      throw new TypeError("transfer must be a sequence");
    }
    const list = [...transfer];
    for (const entry of list) {
      if (typeof entry !== "object" && typeof entry !== "function") {
        throw new TypeError("transfer must hold objects");
      }
    }
    return list;
  }

  // Checks the transfer list, and gives each ArrayBuffer, MessagePort, and stream in it a new
  // one of this realm that the value's clone uses wherever the value refers to it: a copy of
  // the buffer, a port not yet entangled, a stream not yet connected. They are the only
  // transferables there are. Returns the steps that detach each original, whose contents are
  // the clone's from then on.
  // https://html.spec.whatwg.org/multipage/structured-data.html#structuredserializewithtransfer
  function prepareTransfers(list, memory) {
    return list.map((transferable) => {
      if (memory.has(transferable)) throw dataCloneError("An object listed twice");
      if (bindings.isMessagePort?.(transferable)) {
        if (bindings.isDetachedMessagePort(transferable)) throw dataCloneError("A detached MessagePort");
        const port = remember(memory, transferable, bindings.makeMessagePort());
        return () => bindings.moveMessagePort(transferable, port);
      }
      const stream = bindings.streamTransfer?.(transferable);
      if (stream !== undefined) {
        remember(memory, transferable, stream.object);
        return stream.move;
      }
      if (has(sharedBufferLength, transferable)) throw dataCloneError("A SharedArrayBuffer");
      if (!has(bufferLength, transferable)) throw dataCloneError("An object that is not transferable");
      if (bufferDetached.call(transferable)) throw dataCloneError("A detached ArrayBuffer");
      cloneBuffer(transferable, memory);
      return () => bufferTransfer.call(transferable);
    });
  }

  // The value cloned into this realm with the transfer list's objects moved, and what each
  // of them became, in the list's order: what posting a message delivers.
  bindings.serializeWithTransfer = function (value, list) {
    const memory = new Map();
    const moves = prepareTransfers(list, memory);
    const copy = clone(value, memory);
    for (const move of moves) move();
    return { value: copy, transferred: list.map((transferable) => memory.get(transferable)) };
  };

  // https://html.spec.whatwg.org/multipage/structured-data.html#dom-structuredclone
  function structuredClone(value, options = undefined) {
    if (arguments.length < 1) throw new TypeError("structuredClone needs a value");
    return bindings.serializeWithTransfer(value, transferList(options)).value;
  }

  Object.defineProperty(globalThis, "structuredClone", {
    value: structuredClone, writable: true, enumerable: true, configurable: true,
  });
})
