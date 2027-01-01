// A "bytes" ReadableStream's controller, ReadableByteStreamController, with its BYOB request,
// ReadableStreamBYOBRequest, the BYOB reader, ReadableStreamBYOBReader, and a byte stream's
// tee, over the stream and reader records of ReadableStream.js.
// https://streams.spec.whatwg.org/#rbs-controller-class
(function (native, bindings) {
  "use strict";

  const {
    streams, readers, making, check, deferred, handled, isObject,
    close, error, cancel, read, release, desiredSize, canCloseOrEnqueue, create,
  } = bindings.readableStreams;
  const controllers = bindings.sharedWeakMap("readableByteStreamControllers");
  const requests = bindings.sharedWeakMap("readableStreamBYOBRequests");
  const apply = Reflect.apply;
  const { react } = bindings;
  const { Promise } = globalThis;

  // The buffers and views a page passes, read through the intrinsics, which a page cannot patch.
  const typedArrayPrototype = Object.getPrototypeOf(Uint8Array.prototype);
  const getter = (prototype, name) => Object.getOwnPropertyDescriptor(prototype, name).get;
  const typedArrayName = getter(typedArrayPrototype, Symbol.toStringTag);
  const typedArrayBuffer = getter(typedArrayPrototype, "buffer");
  const typedArrayByteOffset = getter(typedArrayPrototype, "byteOffset");
  const typedArrayByteLength = getter(typedArrayPrototype, "byteLength");
  const typedArrayLength = getter(typedArrayPrototype, "length");
  const dataViewBuffer = getter(DataView.prototype, "buffer");
  const dataViewByteOffset = getter(DataView.prototype, "byteOffset");
  const dataViewByteLength = getter(DataView.prototype, "byteLength");
  const bufferByteLength = getter(ArrayBuffer.prototype, "byteLength");
  const bufferDetached = getter(ArrayBuffer.prototype, "detached");
  const bufferTransfer = ArrayBuffer.prototype.transferToFixedLength;
  const bufferSlice = ArrayBuffer.prototype.slice;
  const typedArraySet = typedArrayPrototype.set;
  const isView = ArrayBuffer.isView;
  const typedArrays = {};
  for (const name of [
    "BigInt64Array", "BigUint64Array", "Float16Array", "Float32Array", "Float64Array",
    "Int16Array", "Int32Array", "Int8Array", "Uint16Array", "Uint32Array", "Uint8Array",
    "Uint8ClampedArray",
  ]) {
    if (typeof globalThis[name] === "function") typedArrays[name] = globalThis[name];
  }
  const IntrinsicDataView = DataView;
  const IntrinsicUint8Array = Uint8Array;
  const IntrinsicArrayBuffer = ArrayBuffer;

  const isDetached = (buffer) => apply(bufferDetached, buffer, []);
  // https://streams.spec.whatwg.org/#transfer-array-buffer
  const transfer = (buffer) => apply(bufferTransfer, buffer, []);
  // https://tc39.es/ecma262/#sec-clonearraybuffer
  const cloneBuffer = (buffer, byteOffset, byteLength) =>
    apply(bufferSlice, buffer, [byteOffset, byteOffset + byteLength]);

  // A view's slots, as the standard reads them: its buffer, where it starts, how many bytes it
  // has, the size of its elements, and the constructor that makes another like it.
  function viewParts(view) {
    const name = isView(view) ? apply(typedArrayName, view, []) : undefined;
    if (name !== undefined) {
      const buffer = apply(typedArrayBuffer, view, []);
      return {
        buffer, byteOffset: apply(typedArrayByteOffset, view, []),
        byteLength: apply(typedArrayByteLength, view, []), length: apply(typedArrayLength, view, []),
        elementSize: typedArrays[name].BYTES_PER_ELEMENT, viewConstructor: typedArrays[name],
      };
    }
    const buffer = apply(dataViewBuffer, view, []);
    const detached = isBufferDetached(buffer);
    const byteLength = detached ? 0 : apply(dataViewByteLength, view, []);
    return {
      buffer, byteOffset: detached ? 0 : apply(dataViewByteOffset, view, []),
      byteLength, length: byteLength, elementSize: 1, viewConstructor: IntrinsicDataView,
    };
  }

  // Whether an ArrayBuffer is detached; a SharedArrayBuffer never is.
  function isBufferDetached(buffer) {
    try {
      return isDetached(buffer);
    } catch {
      return false;
    }
  }

  // An IDL ArrayBufferView: a typed array or DataView whose buffer is not shared.
  // https://webidl.spec.whatwg.org/#ArrayBufferView
  function arrayBufferView(value, what) {
    if (!isView(value)) throw new TypeError(`${what} must be an ArrayBufferView`);
    const parts = viewParts(value);
    try {
      apply(bufferByteLength, parts.buffer, []);
    } catch {
      throw new TypeError(`${what} must not be on a SharedArrayBuffer`);
    }
    return parts;
  }

  // An IDL [EnforceRange] unsigned long long.
  // https://webidl.spec.whatwg.org/#abstract-opdef-converttoint
  function enforceRange(value, what) {
    const number = Number(value);
    if (!Number.isFinite(number)) throw new TypeError(`${what} must be a finite number`);
    const integer = Math.trunc(number);
    if (integer < 0 || integer > Number.MAX_SAFE_INTEGER) throw new TypeError(`${what} is out of range`);
    return integer === 0 ? 0 : integer;
  }

  // https://streams.spec.whatwg.org/#dom-underlyingsource-autoallocatechunksize
  bindings.autoAllocateChunkSize = (value) =>
    value === undefined ? undefined : enforceRange(value, "autoAllocateChunkSize");

  // Copies bytes from one buffer to another.
  // https://tc39.es/ecma262/#sec-copydatablockbytes
  function copyBytes(to, toIndex, from, fromIndex, count) {
    const target = new IntrinsicUint8Array(to, toIndex, count);
    apply(typedArraySet, target, [new IntrinsicUint8Array(from, fromIndex, count)]);
  }

  const makeView = (pullInto, byteLength) =>
    new pullInto.viewConstructor(pullInto.buffer, pullInto.byteOffset, byteLength / pullInto.elementSize);

  // https://streams.spec.whatwg.org/#readable-byte-stream-controller-invalidate-byob-request
  function invalidateBYOBRequest(controller) {
    if (controller.byobRequest === null) return;
    const request = requests.get(controller.byobRequest);
    request.controller = undefined;
    request.view = null;
    controller.byobRequest = null;
  }

  // https://streams.spec.whatwg.org/#readable-byte-stream-controller-clear-pending-pull-intos
  function clearPendingPullIntos(controller) {
    invalidateBYOBRequest(controller);
    controller.pendingPullIntos = [];
  }

  function resetQueue(controller) {
    controller.queue = [];
    controller.queueTotalSize = 0;
  }

  function clearAlgorithms(controller) {
    controller.pullAlgorithm = () => Promise.resolve();
    controller.cancelAlgorithm = () => Promise.resolve();
  }

  // https://streams.spec.whatwg.org/#readable-byte-stream-controller-error
  function controllerError(controller, reason) {
    if (controller.stream.state !== "readable") return;
    clearPendingPullIntos(controller);
    resetQueue(controller);
    clearAlgorithms(controller);
    error(controller.stream, reason);
  }

  const hasDefaultReader = (stream) => stream.reader !== undefined && !stream.reader.isBYOB;
  const hasBYOBReader = (stream) => stream.reader !== undefined && stream.reader.isBYOB;

  // https://streams.spec.whatwg.org/#readable-byte-stream-controller-should-call-pull
  function shouldCallPull(controller) {
    const stream = controller.stream;
    if (!canCloseOrEnqueue(controller) || !controller.started) return false;
    if (hasDefaultReader(stream) && stream.reader.readRequests.length > 0) return true;
    if (hasBYOBReader(stream) && stream.reader.readIntoRequests.length > 0) return true;
    return desiredSize(controller) > 0;
  }

  // https://streams.spec.whatwg.org/#readable-byte-stream-controller-call-pull-if-needed
  function callPullIfNeeded(controller) {
    if (!shouldCallPull(controller)) return;
    if (controller.pulling) {
      controller.pullAgain = true;
      return;
    }
    controller.pulling = true;
    react(controller.pullAlgorithm(), () => {
      controller.pulling = false;
      if (controller.pullAgain) {
        controller.pullAgain = false;
        callPullIfNeeded(controller);
      }
    }, (reason) => controllerError(controller, reason));
  }

  // https://streams.spec.whatwg.org/#readable-byte-stream-controller-handle-queue-drain
  function handleQueueDrain(controller) {
    if (controller.queueTotalSize === 0 && controller.closeRequested) {
      clearAlgorithms(controller);
      close(controller.stream);
    } else {
      callPullIfNeeded(controller);
    }
  }

  function enqueueChunk(controller, buffer, byteOffset, byteLength) {
    controller.queue.push({ buffer, byteOffset, byteLength });
    controller.queueTotalSize += byteLength;
  }

  // https://streams.spec.whatwg.org/#abstract-opdef-readablebytestreamcontrollerenqueueclonedchunktoqueue
  function enqueueClonedChunk(controller, buffer, byteOffset, byteLength) {
    let clone;
    try {
      clone = cloneBuffer(buffer, byteOffset, byteLength);
    } catch (reason) {
      controllerError(controller, reason);
      throw reason;
    }
    enqueueChunk(controller, clone, 0, byteLength);
  }

  // https://streams.spec.whatwg.org/#readable-byte-stream-controller-shift-pending-pull-into
  const shiftPendingPullInto = (controller) => controller.pendingPullIntos.shift();

  // https://streams.spec.whatwg.org/#abstract-opdef-readablebytestreamcontrollerenqueuedetachedpullintotoqueue
  function enqueueDetachedPullInto(controller, pullInto) {
    if (pullInto.bytesFilled > 0) {
      enqueueClonedChunk(controller, pullInto.buffer, pullInto.byteOffset, pullInto.bytesFilled);
    }
    shiftPendingPullInto(controller);
  }

  // https://streams.spec.whatwg.org/#abstract-opdef-readablebytestreamcontrollerfillreadrequestfromqueue
  function fillReadRequestFromQueue(controller, readRequest) {
    const entry = controller.queue.shift();
    controller.queueTotalSize -= entry.byteLength;
    handleQueueDrain(controller);
    readRequest.chunk(new IntrinsicUint8Array(entry.buffer, entry.byteOffset, entry.byteLength));
  }

  // https://streams.spec.whatwg.org/#abstract-opdef-readablebytestreamcontrollerprocessreadrequestsusingqueue
  function processReadRequestsUsingQueue(controller) {
    const reader = controller.stream.reader;
    while (reader.readRequests.length > 0) {
      if (controller.queueTotalSize === 0) return;
      fillReadRequestFromQueue(controller, reader.readRequests.shift());
    }
  }

  // https://streams.spec.whatwg.org/#readable-byte-stream-controller-fill-pull-into-descriptor-from-queue
  function fillPullIntoFromQueue(controller, pullInto) {
    const maxBytesToCopy = Math.min(controller.queueTotalSize, pullInto.byteLength - pullInto.bytesFilled);
    const maxBytesFilled = pullInto.bytesFilled + maxBytesToCopy;
    let remaining = maxBytesToCopy;
    let ready = false;
    const maxAlignedBytes = maxBytesFilled - (maxBytesFilled % pullInto.elementSize);
    if (maxAlignedBytes >= pullInto.minimumFill) {
      remaining = maxAlignedBytes - pullInto.bytesFilled;
      ready = true;
    }
    const queue = controller.queue;
    while (remaining > 0) {
      const head = queue[0];
      const bytesToCopy = Math.min(remaining, head.byteLength);
      const destinationStart = pullInto.byteOffset + pullInto.bytesFilled;
      copyBytes(pullInto.buffer, destinationStart, head.buffer, head.byteOffset, bytesToCopy);
      if (head.byteLength === bytesToCopy) {
        queue.shift();
      } else {
        head.byteOffset += bytesToCopy;
        head.byteLength -= bytesToCopy;
      }
      controller.queueTotalSize -= bytesToCopy;
      pullInto.bytesFilled += bytesToCopy;
      remaining -= bytesToCopy;
    }
    return ready;
  }

  // https://streams.spec.whatwg.org/#abstract-opdef-readablebytestreamcontrollerprocesspullintodescriptorsusingqueue
  function processPullIntosUsingQueue(controller) {
    const filled = [];
    while (controller.pendingPullIntos.length > 0) {
      if (controller.queueTotalSize === 0) break;
      const pullInto = controller.pendingPullIntos[0];
      if (fillPullIntoFromQueue(controller, pullInto)) {
        shiftPendingPullInto(controller);
        filled.push(pullInto);
      }
    }
    return filled;
  }

  // https://streams.spec.whatwg.org/#readable-byte-stream-controller-convert-pull-into-descriptor
  function convertPullInto(pullInto) {
    pullInto.buffer = transfer(pullInto.buffer);
    return makeView(pullInto, pullInto.bytesFilled);
  }

  // https://streams.spec.whatwg.org/#readable-byte-stream-controller-commit-pull-into-descriptor
  function commitPullInto(stream, pullInto) {
    const done = stream.state === "closed";
    const filledView = convertPullInto(pullInto);
    const reader = stream.reader;
    if (pullInto.readerType === "default") {
      const readRequest = reader.readRequests.shift();
      if (done) readRequest.close();
      else readRequest.chunk(filledView);
    } else {
      const readIntoRequest = reader.readIntoRequests.shift();
      if (done) readIntoRequest.close(filledView);
      else readIntoRequest.chunk(filledView);
    }
  }

  function commitAll(stream, pullIntos) {
    for (const pullInto of pullIntos) commitPullInto(stream, pullInto);
  }

  // https://streams.spec.whatwg.org/#readable-byte-stream-controller-enqueue
  function controllerEnqueue(controller, chunk) {
    const stream = controller.stream;
    if (controller.closeRequested || stream.state !== "readable") return;
    const { buffer, byteOffset, byteLength } = chunk;
    if (isBufferDetached(buffer)) throw new TypeError("The chunk's buffer is detached");
    const transferred = transfer(buffer);
    if (controller.pendingPullIntos.length > 0) {
      const first = controller.pendingPullIntos[0];
      if (isBufferDetached(first.buffer)) throw new TypeError("The BYOB request's buffer is detached");
      invalidateBYOBRequest(controller);
      first.buffer = transfer(first.buffer);
      if (first.readerType === "none") enqueueDetachedPullInto(controller, first);
    }
    if (hasDefaultReader(stream)) {
      processReadRequestsUsingQueue(controller);
      if (stream.reader.readRequests.length === 0) {
        enqueueChunk(controller, transferred, byteOffset, byteLength);
      } else {
        if (controller.pendingPullIntos.length > 0) shiftPendingPullInto(controller);
        stream.reader.readRequests.shift().chunk(new IntrinsicUint8Array(transferred, byteOffset, byteLength));
      }
    } else if (hasBYOBReader(stream)) {
      enqueueChunk(controller, transferred, byteOffset, byteLength);
      commitAll(stream, processPullIntosUsingQueue(controller));
    } else {
      enqueueChunk(controller, transferred, byteOffset, byteLength);
    }
    callPullIfNeeded(controller);
  }

  // https://streams.spec.whatwg.org/#readable-byte-stream-controller-close
  function controllerClose(controller) {
    if (controller.closeRequested || controller.stream.state !== "readable") return;
    if (controller.queueTotalSize > 0) {
      controller.closeRequested = true;
      return;
    }
    if (controller.pendingPullIntos.length > 0) {
      const first = controller.pendingPullIntos[0];
      if (first.bytesFilled % first.elementSize !== 0) {
        const reason = new TypeError("The stream closed partway through an element");
        controllerError(controller, reason);
        throw reason;
      }
    }
    clearAlgorithms(controller);
    close(controller.stream);
  }

  // https://streams.spec.whatwg.org/#readable-byte-stream-controller-get-byob-request
  function getBYOBRequest(controller) {
    if (controller.byobRequest === null && controller.pendingPullIntos.length > 0) {
      const first = controller.pendingPullIntos[0];
      const view = new IntrinsicUint8Array(
        first.buffer, first.byteOffset + first.bytesFilled, first.byteLength - first.bytesFilled);
      const object = new ReadableStreamBYOBRequest(making);
      requests.set(object, { controller, view });
      controller.byobRequest = object;
    }
    return controller.byobRequest;
  }

  // https://streams.spec.whatwg.org/#readable-byte-stream-controller-respond-in-closed-state
  function respondInClosedState(controller, first) {
    if (first.readerType === "none") shiftPendingPullInto(controller);
    const stream = controller.stream;
    if (!hasBYOBReader(stream)) return;
    const filled = [];
    while (filled.length < stream.reader.readIntoRequests.length) filled.push(shiftPendingPullInto(controller));
    commitAll(stream, filled);
  }

  // https://streams.spec.whatwg.org/#readable-byte-stream-controller-respond-in-readable-state
  function respondInReadableState(controller, bytesWritten, pullInto) {
    pullInto.bytesFilled += bytesWritten;
    const stream = controller.stream;
    if (pullInto.readerType === "none") {
      enqueueDetachedPullInto(controller, pullInto);
      commitAll(stream, processPullIntosUsingQueue(controller));
      return;
    }
    if (pullInto.bytesFilled < pullInto.minimumFill) return;
    shiftPendingPullInto(controller);
    const remainderSize = pullInto.bytesFilled % pullInto.elementSize;
    if (remainderSize > 0) {
      const end = pullInto.byteOffset + pullInto.bytesFilled;
      enqueueClonedChunk(controller, pullInto.buffer, end - remainderSize, remainderSize);
    }
    pullInto.bytesFilled -= remainderSize;
    const filled = processPullIntosUsingQueue(controller);
    commitPullInto(stream, pullInto);
    commitAll(stream, filled);
  }

  // https://streams.spec.whatwg.org/#readable-byte-stream-controller-respond-internal
  function respondInternal(controller, bytesWritten) {
    const first = controller.pendingPullIntos[0];
    invalidateBYOBRequest(controller);
    if (controller.stream.state === "closed") respondInClosedState(controller, first);
    else respondInReadableState(controller, bytesWritten, first);
    callPullIfNeeded(controller);
  }

  // https://streams.spec.whatwg.org/#readable-byte-stream-controller-respond
  function respond(controller, bytesWritten) {
    const first = controller.pendingPullIntos[0];
    if (controller.stream.state === "closed") {
      if (bytesWritten !== 0) throw new TypeError("A closed stream can only respond with 0 bytes");
    } else {
      if (bytesWritten === 0) throw new TypeError("A readable stream cannot respond with 0 bytes");
      if (first.bytesFilled + bytesWritten > first.byteLength) {
        throw new RangeError("bytesWritten is more than the view holds");
      }
    }
    first.buffer = transfer(first.buffer);
    respondInternal(controller, bytesWritten);
  }

  // https://streams.spec.whatwg.org/#readable-byte-stream-controller-respond-with-new-view
  function respondWithNewView(controller, view) {
    const first = controller.pendingPullIntos[0];
    if (controller.stream.state === "closed") {
      if (view.byteLength !== 0) throw new TypeError("A closed stream can only respond with an empty view");
    } else if (view.byteLength === 0) {
      throw new TypeError("A readable stream cannot respond with an empty view");
    }
    if (first.byteOffset + first.bytesFilled !== view.byteOffset) {
      throw new RangeError("The view does not start where the request's view does");
    }
    if (first.bufferByteLength !== apply(bufferByteLength, view.buffer, [])) {
      throw new RangeError("The view's buffer is not the request's buffer's length");
    }
    if (first.bytesFilled + view.byteLength > first.byteLength) {
      throw new RangeError("The view is longer than the request's view");
    }
    const viewByteLength = view.byteLength;
    first.buffer = transfer(view.buffer);
    respondInternal(controller, viewByteLength);
  }

  // https://streams.spec.whatwg.org/#readable-byte-stream-controller-pull-into
  function pullInto(controller, view, min, readIntoRequest) {
    const stream = controller.stream;
    const { elementSize, viewConstructor, byteOffset, byteLength } = view;
    let buffer;
    try {
      buffer = transfer(view.buffer);
    } catch (reason) {
      readIntoRequest.error(reason);
      return;
    }
    const descriptor = {
      buffer, bufferByteLength: apply(bufferByteLength, buffer, []), byteOffset, byteLength,
      bytesFilled: 0, minimumFill: min * elementSize, elementSize, viewConstructor, readerType: "byob",
    };
    if (controller.pendingPullIntos.length > 0) {
      controller.pendingPullIntos.push(descriptor);
      stream.reader.readIntoRequests.push(readIntoRequest);
      return;
    }
    if (stream.state === "closed") {
      readIntoRequest.close(new viewConstructor(descriptor.buffer, descriptor.byteOffset, 0));
      return;
    }
    if (controller.queueTotalSize > 0) {
      if (fillPullIntoFromQueue(controller, descriptor)) {
        const filledView = convertPullInto(descriptor);
        handleQueueDrain(controller);
        readIntoRequest.chunk(filledView);
        return;
      }
      if (controller.closeRequested) {
        const reason = new TypeError("The stream closed partway through an element");
        controllerError(controller, reason);
        readIntoRequest.error(reason);
        return;
      }
    }
    controller.pendingPullIntos.push(descriptor);
    stream.reader.readIntoRequests.push(readIntoRequest);
    callPullIfNeeded(controller);
  }

  // https://streams.spec.whatwg.org/#rbs-controller-private-pull
  function pullSteps(controller, readRequest) {
    const stream = controller.stream;
    if (controller.queueTotalSize > 0) {
      fillReadRequestFromQueue(controller, readRequest);
      return;
    }
    const size = controller.autoAllocateChunkSize;
    if (size !== undefined) {
      let buffer;
      try {
        buffer = new IntrinsicArrayBuffer(size);
      } catch (reason) {
        readRequest.error(reason);
        return;
      }
      controller.pendingPullIntos.push({
        buffer, bufferByteLength: size, byteOffset: 0, byteLength: size, bytesFilled: 0,
        minimumFill: 1, elementSize: 1, viewConstructor: IntrinsicUint8Array, readerType: "default",
      });
    }
    stream.reader.readRequests.push(readRequest);
    callPullIfNeeded(controller);
  }

  // https://streams.spec.whatwg.org/#rbs-controller-private-cancel
  function cancelSteps(controller, reason) {
    clearPendingPullIntos(controller);
    resetQueue(controller);
    const result = controller.cancelAlgorithm(reason);
    clearAlgorithms(controller);
    return result;
  }

  // https://streams.spec.whatwg.org/#abstract-opdef-readablebytestreamcontroller-releasesteps
  function releaseSteps(controller) {
    if (controller.pendingPullIntos.length === 0) return;
    const first = controller.pendingPullIntos[0];
    first.readerType = "none";
    controller.pendingPullIntos = [first];
  }

  // https://streams.spec.whatwg.org/#set-up-readable-byte-stream-controller
  function setUpController(stream, start, pull, cancelAlgorithm, highWaterMark, autoAllocateChunkSize) {
    const object = new ReadableByteStreamController(making);
    const controller = {
      isByteController: true, stream, object, queue: [], queueTotalSize: 0, pendingPullIntos: [],
      byobRequest: null, started: false, closeRequested: false, pulling: false, pullAgain: false,
      highWaterMark, autoAllocateChunkSize, pullAlgorithm: () => pull(object),
      cancelAlgorithm, pullSteps: (request) => pullSteps(controller, request),
      cancelSteps: (reason) => cancelSteps(controller, reason),
      releaseSteps: () => releaseSteps(controller),
    };
    controllers.set(object, controller);
    stream.controller = controller;
    const started = start(object);
    // "A promise resolved with" the result, as for a default controller.
    // https://webidl.spec.whatwg.org/#a-promise-resolved-with
    react(new Promise((resolve) => resolve(started)), () => {
      controller.started = true;
      callPullIfNeeded(controller);
    }, (reason) => controllerError(controller, reason));
    return controller;
  }

  // A promise of what calling a source's method gives, rejected if it throws.
  function promiseCall(method, source, argument) {
    if (method === undefined) return Promise.resolve();
    try {
      return Promise.resolve(apply(method, source, [argument]));
    } catch (reason) {
      return Promise.reject(reason);
    }
  }

  // https://streams.spec.whatwg.org/#set-up-readable-byte-stream-controller-from-underlying-source
  bindings.setUpByteStreamFromSource = function (stream, source, given) {
    const { cancelMethod, pullMethod, startMethod, highWaterMark, autoAllocateChunkSize } = given;
    if (autoAllocateChunkSize === 0) throw new TypeError("autoAllocateChunkSize cannot be 0");
    setUpController(
      stream,
      (object) => (startMethod === undefined ? undefined : apply(startMethod, source, [object])),
      (object) => promiseCall(pullMethod, source, object),
      (reason) => promiseCall(cancelMethod, source, reason),
      highWaterMark, autoAllocateChunkSize);
  };

  // https://streams.spec.whatwg.org/#create-readable-byte-stream
  function createByteStream(pull, cancelAlgorithm) {
    let controller;
    const object = create((stream) => {
      controller = setUpController(stream, () => undefined, pull, cancelAlgorithm, 0, undefined);
    });
    return { object, controller };
  }

  class ReadableByteStreamController {
    constructor(token = undefined) {
      if (token !== making) throw new TypeError("Illegal constructor");
    }

    get byobRequest() { return getBYOBRequest(check(controllers, this)); }

    get desiredSize() { return desiredSize(check(controllers, this)); }

    close() {
      const controller = check(controllers, this);
      if (controller.closeRequested) throw new TypeError("The stream is already closing");
      if (controller.stream.state !== "readable") throw new TypeError("The stream cannot be closed");
      controllerClose(controller);
    }

    // https://streams.spec.whatwg.org/#rbs-controller-enqueue
    enqueue(chunk) {
      const controller = check(controllers, this);
      const view = arrayBufferView(chunk, "The chunk");
      if (view.byteLength === 0) throw new TypeError("The chunk is empty");
      if (apply(bufferByteLength, view.buffer, []) === 0) throw new TypeError("The chunk's buffer is empty");
      if (controller.closeRequested) throw new TypeError("The stream is closing");
      if (controller.stream.state !== "readable") throw new TypeError("The stream cannot be enqueued to");
      controllerEnqueue(controller, view);
    }

    error(reason = undefined) {
      controllerError(check(controllers, this), reason);
    }
  }

  class ReadableStreamBYOBRequest {
    constructor(token = undefined) {
      if (token !== making) throw new TypeError("Illegal constructor");
    }

    get view() { return check(requests, this).view; }

    // https://streams.spec.whatwg.org/#rs-byob-request-respond
    respond(bytesWritten) {
      const request = check(requests, this);
      const written = enforceRange(bytesWritten, "bytesWritten");
      if (request.controller === undefined) throw new TypeError("The request was already answered");
      if (isBufferDetached(viewParts(request.view).buffer)) throw new TypeError("The view's buffer is detached");
      respond(request.controller, written);
    }

    // https://streams.spec.whatwg.org/#rs-byob-request-respond-with-new-view
    respondWithNewView(view) {
      const request = check(requests, this);
      const parts = arrayBufferView(view, "The view");
      if (request.controller === undefined) throw new TypeError("The request was already answered");
      if (isBufferDetached(parts.buffer)) throw new TypeError("The view's buffer is detached");
      respondWithNewView(request.controller, parts);
    }
  }

  // https://streams.spec.whatwg.org/#set-up-readable-stream-byob-reader
  function setUpBYOBReader(object, stream) {
    if (stream.reader !== undefined) throw new TypeError("The stream is locked");
    if (!stream.controller.isByteController) throw new TypeError("The stream is not a byte stream");
    const reader = { stream, isBYOB: true, readIntoRequests: [], closed: deferred() };
    stream.reader = reader;
    if (stream.state === "closed") reader.closed.resolve(undefined);
    if (stream.state === "errored") {
      reader.closed.reject(stream.storedError);
      handled(reader.closed.promise);
    }
    readers.set(object, reader);
    return reader;
  }

  // https://streams.spec.whatwg.org/#readable-stream-byob-reader-read
  function byobRead(reader, view, min, readIntoRequest) {
    const stream = reader.stream;
    stream.disturbed = true;
    if (stream.state === "errored") readIntoRequest.error(stream.storedError);
    else pullInto(stream.controller, view, min, readIntoRequest);
  }

  // The minimum a BYOB read() fills, from its options.
  // https://streams.spec.whatwg.org/#dictdef-readablestreambyobreaderreadoptions
  function readMinimum(options) {
    if (options !== undefined && options !== null && !isObject(options)) {
      throw new TypeError("The options must be an object");
    }
    return options?.min === undefined ? 1 : enforceRange(options.min, "min");
  }

  // A BYOB reader's record, or undefined for any other object.
  const byobReaderOf = (object) => {
    const reader = readers.get(object);
    return reader !== undefined && reader.isBYOB ? reader : undefined;
  };

  function checkBYOBReader(object) {
    const reader = byobReaderOf(object);
    if (reader === undefined) throw new TypeError("Illegal invocation");
    return reader;
  }

  class ReadableStreamBYOBReader {
    constructor(streamObject) {
      setUpBYOBReader(this, check(streams, streamObject));
    }

    get closed() { return byobReaderOf(this)?.closed.promise ?? Promise.reject(new TypeError("Illegal invocation")); }

    // https://streams.spec.whatwg.org/#byob-reader-read
    read(view, options = undefined) {
      const reader = byobReaderOf(this);
      if (reader === undefined) return Promise.reject(new TypeError("Illegal invocation"));
      let parts;
      let min;
      try {
        parts = arrayBufferView(view, "The view");
        min = readMinimum(options);
      } catch (reason) {
        return Promise.reject(reason);
      }
      if (parts.byteLength === 0) return Promise.reject(new TypeError("The view is empty"));
      if (apply(bufferByteLength, parts.buffer, []) === 0) {
        return Promise.reject(new TypeError("The view's buffer is empty"));
      }
      if (isBufferDetached(parts.buffer)) return Promise.reject(new TypeError("The view's buffer is detached"));
      if (min === 0) return Promise.reject(new TypeError("min cannot be 0"));
      if (min > parts.length) return Promise.reject(new RangeError("min is more than the view holds"));
      if (reader.stream === undefined) return Promise.reject(new TypeError("The reader is released"));
      const result = deferred();
      byobRead(reader, parts, min, {
        chunk: (value) => result.resolve({ value, done: false }),
        close: (value) => result.resolve({ value, done: true }),
        error: (reason) => result.reject(reason),
      });
      return result.promise;
    }

    releaseLock() {
      const reader = checkBYOBReader(this);
      if (reader.stream !== undefined) release(reader);
    }

    cancel(reason = undefined) {
      const reader = byobReaderOf(this);
      if (reader === undefined) return Promise.reject(new TypeError("Illegal invocation"));
      if (reader.stream === undefined) return Promise.reject(new TypeError("The reader is released"));
      return cancel(reader.stream, reason);
    }
  }

  // https://streams.spec.whatwg.org/#abstract-opdef-cloneasuint8array
  function cloneAsUint8Array(view) {
    const { buffer, byteOffset, byteLength } = viewParts(view);
    return new IntrinsicUint8Array(cloneBuffer(buffer, byteOffset, byteLength));
  }

  // https://streams.spec.whatwg.org/#abstract-opdef-readablebytestreamtee
  bindings.byteStreamTee = function (streamObject) {
    const stream = streams.get(streamObject);
    const readerObject = () => new bindings.interfaces.ReadableStreamDefaultReader(streamObject);
    let reader = readers.get(readerObject());
    let reading = false;
    let readAgainForBranch1 = false;
    let readAgainForBranch2 = false;
    let canceled1 = false;
    let canceled2 = false;
    let reason1;
    let reason2;
    let branch1;
    let branch2;
    const cancelPromise = deferred();

    const forwardReaderError = (thisReader) => {
      react(thisReader.closed.promise, undefined, (reason) => {
        if (thisReader !== reader) return;
        controllerError(branch1.controller, reason);
        controllerError(branch2.controller, reason);
        if (!canceled1 || !canceled2) cancelPromise.resolve(undefined);
      });
    };
    const readAgain = () => {
      if (readAgainForBranch1) pull1();
      else if (readAgainForBranch2) pull2();
    };
    const cloneFailed = (reason) => {
      controllerError(branch1.controller, reason);
      controllerError(branch2.controller, reason);
      cancelPromise.resolve(cancel(stream, reason));
    };

    const pullWithDefaultReader = () => {
      if (reader.isBYOB) {
        release(reader);
        reader = readers.get(readerObject());
        forwardReaderError(reader);
      }
      read(reader, {
        chunk: (chunk) => queueMicrotask(() => {
          readAgainForBranch1 = false;
          readAgainForBranch2 = false;
          let chunk2 = chunk;
          if (!canceled1 && !canceled2) {
            try {
              chunk2 = cloneAsUint8Array(chunk);
            } catch (reason) {
              cloneFailed(reason);
              return;
            }
          }
          if (!canceled1) controllerEnqueue(branch1.controller, viewParts(chunk));
          if (!canceled2) controllerEnqueue(branch2.controller, viewParts(chunk2));
          reading = false;
          readAgain();
        }),
        close: () => {
          reading = false;
          if (!canceled1) controllerClose(branch1.controller);
          if (!canceled2) controllerClose(branch2.controller);
          if (branch1.controller.pendingPullIntos.length > 0) respond(branch1.controller, 0);
          if (branch2.controller.pendingPullIntos.length > 0) respond(branch2.controller, 0);
          if (!canceled1 || !canceled2) cancelPromise.resolve(undefined);
        },
        error: () => { reading = false; },
      });
    };

    const pullWithBYOBReader = (view, forBranch2) => {
      if (!reader.isBYOB) {
        release(reader);
        reader = setUpBYOBReader(Object.create(ReadableStreamBYOBReader.prototype), stream);
        forwardReaderError(reader);
      }
      const byobBranch = forBranch2 ? branch2 : branch1;
      const otherBranch = forBranch2 ? branch1 : branch2;
      byobRead(reader, viewParts(view), 1, {
        chunk: (chunk) => queueMicrotask(() => {
          readAgainForBranch1 = false;
          readAgainForBranch2 = false;
          const byobCanceled = forBranch2 ? canceled2 : canceled1;
          const otherCanceled = forBranch2 ? canceled1 : canceled2;
          if (!otherCanceled) {
            let cloned;
            try {
              cloned = cloneAsUint8Array(chunk);
            } catch (reason) {
              cloneFailed(reason);
              return;
            }
            if (!byobCanceled) respondWithNewView(byobBranch.controller, viewParts(chunk));
            controllerEnqueue(otherBranch.controller, viewParts(cloned));
          } else if (!byobCanceled) {
            respondWithNewView(byobBranch.controller, viewParts(chunk));
          }
          reading = false;
          readAgain();
        }),
        close: (chunk) => {
          reading = false;
          const byobCanceled = forBranch2 ? canceled2 : canceled1;
          const otherCanceled = forBranch2 ? canceled1 : canceled2;
          if (!byobCanceled) controllerClose(byobBranch.controller);
          if (!otherCanceled) controllerClose(otherBranch.controller);
          if (chunk !== undefined) {
            if (!byobCanceled) respondWithNewView(byobBranch.controller, viewParts(chunk));
            if (!otherCanceled && otherBranch.controller.pendingPullIntos.length > 0) {
              respond(otherBranch.controller, 0);
            }
          }
          if (!byobCanceled || !otherCanceled) cancelPromise.resolve(undefined);
        },
        error: () => { reading = false; },
      });
    };

    const pullBranch = (branch, forBranch2) => {
      if (reading) {
        if (forBranch2) readAgainForBranch2 = true;
        else readAgainForBranch1 = true;
        return Promise.resolve();
      }
      reading = true;
      const byobRequest = getBYOBRequest(branch.controller);
      if (byobRequest === null) pullWithDefaultReader();
      else pullWithBYOBReader(requests.get(byobRequest).view, forBranch2);
      return Promise.resolve();
    };
    const pull1 = () => pullBranch(branch1, false);
    const pull2 = () => pullBranch(branch2, true);
    const cancel1 = (reason) => {
      canceled1 = true;
      reason1 = reason;
      if (canceled2) cancelPromise.resolve(cancel(stream, [reason1, reason2]));
      return cancelPromise.promise;
    };
    const cancel2 = (reason) => {
      canceled2 = true;
      reason2 = reason;
      if (canceled1) cancelPromise.resolve(cancel(stream, [reason1, reason2]));
      return cancelPromise.promise;
    };

    branch1 = createByteStream(pull1, cancel1);
    branch2 = createByteStream(pull2, cancel2);
    forwardReaderError(reader);
    return [branch1.object, branch2.object];
  };

  for (const [constructor, tag] of [
    [ReadableByteStreamController, "ReadableByteStreamController"],
    [ReadableStreamBYOBReader, "ReadableStreamBYOBReader"],
    [ReadableStreamBYOBRequest, "ReadableStreamBYOBRequest"],
  ]) {
    Object.defineProperty(constructor.prototype, Symbol.toStringTag, { value: tag, configurable: true });
  }

  bindings.expose("ReadableByteStreamController", ReadableByteStreamController);
  bindings.expose("ReadableStreamBYOBReader", ReadableStreamBYOBReader);
  bindings.expose("ReadableStreamBYOBRequest", ReadableStreamBYOBRequest);
})
