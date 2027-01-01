// WritableStream with its default controller and writer. Every realm of the agent shares the
// records, so a method of one realm works on another realm's stream; a stream's writer is
// made in the stream's own realm.
// https://streams.spec.whatwg.org/#ws-class
(function (native, bindings) {
  "use strict";

  const streams = bindings.sharedWeakMap("writableStreams");
  const controllers = bindings.sharedWeakMap("writableStreamDefaultControllers");
  const writers = bindings.sharedWeakMap("writableStreamDefaultWriters");
  const making = Symbol("making a stream object");
  // Calls a page's function without looking up its own call or apply, which a page may
  // replace.
  const apply = Reflect.apply;
  const { react } = bindings;
  const { Promise } = globalThis;
  const closeSentinel = Symbol("close");

  function check(map, object) {
    const found = map.get(object);
    if (found === undefined) throw new TypeError("Illegal invocation");
    return found;
  }

  function deferred() {
    const result = { settled: false };
    result.promise = new Promise((resolve, reject) => {
      result.resolve = (value) => {
        result.settled = true;
        resolve(value);
      };
      result.reject = (reason) => {
        result.settled = true;
        reject(reason);
      };
    });
    return result;
  }

  function rejected(promise) {
    react(promise.promise, undefined, () => {});
    return promise;
  }

  const closeQueuedOrInFlight = (stream) =>
    stream.closeRequest !== undefined || stream.inFlightCloseRequest !== undefined;
  const operationInFlight = (stream) =>
    stream.inFlightWriteRequest !== undefined || stream.inFlightCloseRequest !== undefined;

  function desiredSize(controller) {
    return controller.highWaterMark - controller.queueTotalSize;
  }

  function clearAlgorithms(controller) {
    controller.writeAlgorithm = undefined;
    controller.closeAlgorithm = undefined;
    controller.abortAlgorithm = undefined;
    controller.sizeAlgorithm = undefined;
  }

  // https://streams.spec.whatwg.org/#writable-stream-update-backpressure
  function updateBackpressure(stream, backpressure) {
    const writer = stream.writer;
    if (writer !== undefined && backpressure !== stream.backpressure) {
      if (backpressure) writer.ready = deferred();
      else writer.ready.resolve(undefined);
    }
    stream.backpressure = backpressure;
  }

  // https://streams.spec.whatwg.org/#writable-stream-start-erroring
  function startErroring(stream, reason) {
    stream.state = "erroring";
    stream.storedError = reason;
    const writer = stream.writer;
    if (writer !== undefined) ensureReadyRejected(writer, reason);
    if (!operationInFlight(stream) && stream.controller.started) finishErroring(stream);
  }

  function rejectCloseAndClosedIfNeeded(stream) {
    if (stream.closeRequest !== undefined) {
      stream.closeRequest.reject(stream.storedError);
      stream.closeRequest = undefined;
    }
    const writer = stream.writer;
    if (writer !== undefined) {
      writer.closed.reject(stream.storedError);
      rejected(writer.closed);
    }
  }

  // https://streams.spec.whatwg.org/#writable-stream-finish-erroring
  function finishErroring(stream) {
    stream.state = "errored";
    const controller = stream.controller;
    controller.queue = [];
    controller.queueTotalSize = 0;
    for (const request of stream.writeRequests.splice(0)) request.reject(stream.storedError);
    const abortRequest = stream.pendingAbortRequest;
    if (abortRequest === undefined) {
      rejectCloseAndClosedIfNeeded(stream);
      return;
    }
    stream.pendingAbortRequest = undefined;
    if (abortRequest.wasAlreadyErroring) {
      abortRequest.promise.reject(stream.storedError);
      rejectCloseAndClosedIfNeeded(stream);
      return;
    }
    const result = controller.abortAlgorithm(abortRequest.reason);
    clearAlgorithms(controller);
    react(result, () => {
      abortRequest.promise.resolve(undefined);
      rejectCloseAndClosedIfNeeded(stream);
    }, (reason) => {
      abortRequest.promise.reject(reason);
      rejectCloseAndClosedIfNeeded(stream);
    });
  }

  function dealWithRejection(stream, reason) {
    if (stream.state === "writable") startErroring(stream, reason);
    else finishErroring(stream);
  }

  // https://streams.spec.whatwg.org/#writable-stream-abort
  function abort(stream, reason) {
    if (stream.state === "closed" || stream.state === "errored") return Promise.resolve(undefined);
    stream.controller.abortController.abort(reason);
    if (stream.state === "closed" || stream.state === "errored") return Promise.resolve(undefined);
    if (stream.pendingAbortRequest !== undefined) return stream.pendingAbortRequest.promise.promise;
    const wasAlreadyErroring = stream.state === "erroring";
    const promise = deferred();
    stream.pendingAbortRequest = { promise, reason: wasAlreadyErroring ? undefined : reason, wasAlreadyErroring };
    if (!wasAlreadyErroring) startErroring(stream, reason);
    return promise.promise;
  }

  // https://streams.spec.whatwg.org/#writable-stream-close
  function close(stream) {
    if (stream.state === "closed" || stream.state === "errored") {
      return Promise.reject(new TypeError("The stream is closed or errored"));
    }
    const promise = deferred();
    stream.closeRequest = promise;
    if (stream.writer !== undefined && stream.backpressure && stream.state === "writable") {
      stream.writer.ready.resolve(undefined);
    }
    const controller = stream.controller;
    controller.queue.push({ value: closeSentinel, size: 0 });
    advanceQueueIfNeeded(controller);
    return promise.promise;
  }

  // https://streams.spec.whatwg.org/#writable-stream-default-controller-advance-queue-if-needed
  function advanceQueueIfNeeded(controller) {
    const stream = controller.stream;
    if (!controller.started || stream.inFlightWriteRequest !== undefined) return;
    if (stream.state === "erroring") {
      finishErroring(stream);
      return;
    }
    if (controller.queue.length === 0) return;
    const { value } = controller.queue[0];
    if (value === closeSentinel) processClose(controller);
    else processWrite(controller, value);
  }

  function processClose(controller) {
    const stream = controller.stream;
    stream.inFlightCloseRequest = stream.closeRequest;
    stream.closeRequest = undefined;
    controller.queue.shift();
    const result = controller.closeAlgorithm();
    clearAlgorithms(controller);
    react(result, () => {
      stream.inFlightCloseRequest.resolve(undefined);
      stream.inFlightCloseRequest = undefined;
      if (stream.state === "erroring") {
        stream.storedError = undefined;
        if (stream.pendingAbortRequest !== undefined) {
          stream.pendingAbortRequest.promise.resolve(undefined);
          stream.pendingAbortRequest = undefined;
        }
      }
      stream.state = "closed";
      if (stream.writer !== undefined) stream.writer.closed.resolve(undefined);
    }, (reason) => {
      stream.inFlightCloseRequest.reject(reason);
      stream.inFlightCloseRequest = undefined;
      if (stream.pendingAbortRequest !== undefined) {
        stream.pendingAbortRequest.promise.reject(reason);
        stream.pendingAbortRequest = undefined;
      }
      dealWithRejection(stream, reason);
    });
  }

  function processWrite(controller, chunk) {
    const stream = controller.stream;
    stream.inFlightWriteRequest = stream.writeRequests.shift();
    react(controller.writeAlgorithm(chunk), () => {
      stream.inFlightWriteRequest.resolve(undefined);
      stream.inFlightWriteRequest = undefined;
      const { size } = controller.queue.shift();
      controller.queueTotalSize = Math.max(0, controller.queueTotalSize - size);
      if (!closeQueuedOrInFlight(stream) && stream.state === "writable") {
        updateBackpressure(stream, desiredSize(controller) <= 0);
      }
      advanceQueueIfNeeded(controller);
    }, (reason) => {
      if (stream.state === "writable") clearAlgorithms(controller);
      stream.inFlightWriteRequest.reject(reason);
      stream.inFlightWriteRequest = undefined;
      dealWithRejection(stream, reason);
    });
  }

  function controllerError(controller, reason) {
    clearAlgorithms(controller);
    startErroring(controller.stream, reason);
  }

  // https://streams.spec.whatwg.org/#writable-stream-default-writer-write
  function write(writer, chunk) {
    const stream = writer.stream;
    const controller = stream.controller;
    let size = 1;
    if (controller.sizeAlgorithm !== undefined) {
      try {
        size = controller.sizeAlgorithm(chunk);
      } catch (reason) {
        if (stream.state === "writable") controllerError(controller, reason);
      }
    }
    if (stream !== writer.stream) return Promise.reject(new TypeError("The writer was released"));
    if (stream.state === "errored") return Promise.reject(stream.storedError);
    if (closeQueuedOrInFlight(stream) || stream.state === "closed") {
      return Promise.reject(new TypeError("The stream is closing or closed"));
    }
    if (stream.state === "erroring") return Promise.reject(stream.storedError);
    const promise = deferred();
    stream.writeRequests.push(promise);
    const number = Number(size);
    if (!(number >= 0) || number === Infinity) {
      if (stream.state === "writable") controllerError(controller, new RangeError("Invalid chunk size"));
      return promise.promise;
    }
    controller.queue.push({ value: chunk, size: number });
    controller.queueTotalSize += number;
    if (!closeQueuedOrInFlight(stream) && stream.state === "writable") {
      updateBackpressure(stream, desiredSize(controller) <= 0);
    }
    advanceQueueIfNeeded(controller);
    return promise.promise;
  }

  function ensureReadyRejected(writer, reason) {
    if (writer.ready.settled) writer.ready = deferred();
    writer.ready.reject(reason);
    rejected(writer.ready);
  }

  // https://streams.spec.whatwg.org/#writable-stream-default-writer-release
  // https://streams.spec.whatwg.org/#writable-stream-default-writer-ensure-closed-promise-rejected
  // goes by whether the promise is still pending, not by the stream's state: an abort whose
  // sink has not answered leaves the stream errored and the promise pending.
  function release(writer) {
    const stream = writer.stream;
    const reason = new TypeError("The writer's lock was released");
    ensureReadyRejected(writer, reason);
    if (writer.closed.settled) writer.closed = deferred();
    writer.closed.reject(reason);
    rejected(writer.closed);
    stream.writer = undefined;
    writer.stream = undefined;
  }

  function method(sink, name) {
    const value = sink[name];
    if (value === undefined) return undefined;
    if (typeof value !== "function") throw new TypeError(`${name} must be a function`);
    return value;
  }

  function promiseCall(callback, target, ...rest) {
    if (callback === undefined) return Promise.resolve();
    try {
      return Promise.resolve(apply(callback, target, rest));
    } catch (reason) {
      return Promise.reject(reason);
    }
  }

  class WritableStreamDefaultController {
    constructor(token = undefined) {
      if (token !== making) throw new TypeError("Illegal constructor");
    }
    get signal() { return check(controllers, this).abortController.signal; }
    error(reason = undefined) {
      const controller = check(controllers, this);
      if (controller.stream.state !== "writable") return;
      controllerError(controller, reason);
    }
  }

  class WritableStreamDefaultWriter {
    constructor(streamObject) {
      const stream = check(streams, streamObject);
      if (stream.writer !== undefined) throw new TypeError("The stream is locked");
      const writer = { stream, ready: deferred(), closed: deferred() };
      stream.writer = writer;
      if (stream.state === "writable") {
        if (closeQueuedOrInFlight(stream) || !stream.backpressure) writer.ready.resolve(undefined);
      } else if (stream.state === "erroring") {
        writer.ready.reject(stream.storedError);
        rejected(writer.ready);
      } else if (stream.state === "closed") {
        writer.ready.resolve(undefined);
        writer.closed.resolve(undefined);
      } else {
        writer.ready.reject(stream.storedError);
        writer.closed.reject(stream.storedError);
        rejected(writer.ready);
        rejected(writer.closed);
      }
      writers.set(this, writer);
    }

    // A promise attribute's getter rejects for a wrong this, as Web IDL has it.
    get closed() { return writers.get(this)?.closed.promise ?? Promise.reject(new TypeError("Illegal invocation")); }
    get ready() { return writers.get(this)?.ready.promise ?? Promise.reject(new TypeError("Illegal invocation")); }

    get desiredSize() {
      const { stream } = check(writers, this);
      if (stream === undefined) throw new TypeError("The writer was released");
      if (stream.state === "errored" || stream.state === "erroring") return null;
      if (stream.state === "closed") return 0;
      return desiredSize(stream.controller);
    }

    abort(reason = undefined) {
      const writer = writers.get(this);
      if (writer === undefined || writer.stream === undefined) {
        return Promise.reject(new TypeError("The writer was released"));
      }
      return abort(writer.stream, reason);
    }

    close() {
      const writer = writers.get(this);
      if (writer === undefined || writer.stream === undefined) {
        return Promise.reject(new TypeError("The writer was released"));
      }
      if (closeQueuedOrInFlight(writer.stream)) return Promise.reject(new TypeError("The stream is closing"));
      return close(writer.stream);
    }

    releaseLock() {
      const writer = check(writers, this);
      if (writer.stream !== undefined) release(writer);
    }

    write(chunk = undefined) {
      const writer = writers.get(this);
      if (writer === undefined || writer.stream === undefined) {
        return Promise.reject(new TypeError("The writer was released"));
      }
      return write(writer, chunk);
    }
  }

  class WritableStream {
    // https://streams.spec.whatwg.org/#ws-constructor
    constructor(underlyingSink = undefined, strategy = undefined) {
      // Web IDL converts the strategy; the steps convert the sink after it, its members in
      // order.
      const convertedStrategy = bindings.convertQueuingStrategy(strategy);
      if (underlyingSink !== undefined && underlyingSink !== null &&
          typeof underlyingSink !== "object" && typeof underlyingSink !== "function") {
        throw new TypeError("The underlying sink must be an object");
      }
      const sink = underlyingSink ?? { __proto__: null };
      const abortMethod = method(sink, "abort");
      const closeMethod = method(sink, "close");
      const startMethod = method(sink, "start");
      const type = sink.type;
      const writeMethod = method(sink, "write");
      if (type !== undefined) throw new RangeError("A writable stream has no type");
      const { highWaterMark, size } = bindings.extractQueuingStrategy(convertedStrategy, 1);
      const stream = {
        realm, state: "writable", storedError: undefined, writer: undefined, writeRequests: [],
        inFlightWriteRequest: undefined, closeRequest: undefined, inFlightCloseRequest: undefined,
        pendingAbortRequest: undefined, backpressure: false,
      };
      streams.set(this, stream);
      const controllerObject = new WritableStreamDefaultController(making);
      const controller = {
        stream, queue: [], queueTotalSize: 0, started: false, highWaterMark, sizeAlgorithm: size,
        abortController: new bindings.interfaces.AbortController(),
        writeAlgorithm: (chunk) => promiseCall(writeMethod, sink, chunk, controllerObject),
        closeAlgorithm: () => promiseCall(closeMethod, sink),
        abortAlgorithm: (reason) => promiseCall(abortMethod, sink, reason),
      };
      stream.controller = controller;
      controllers.set(controllerObject, controller);
      updateBackpressure(stream, desiredSize(controller) <= 0);
      const started = startMethod === undefined ? undefined : apply(startMethod, sink, [controllerObject]);
      // "A promise resolved with" the result: a new promise, which adopts a promise two
      // microtasks later, where Promise.resolve() would hand the same promise back.
      // https://webidl.spec.whatwg.org/#a-promise-resolved-with
      react(new Promise((resolve) => resolve(started)), () => {
        controller.started = true;
        advanceQueueIfNeeded(controller);
      }, (reason) => {
        controller.started = true;
        dealWithRejection(stream, reason);
      });
    }

    get locked() { return check(streams, this).writer !== undefined; }

    abort(reason = undefined) {
      const stream = streams.get(this);
      if (stream === undefined) return Promise.reject(new TypeError("Illegal invocation"));
      if (stream.writer !== undefined) return Promise.reject(new TypeError("The stream is locked"));
      return abort(stream, reason);
    }

    close() {
      const stream = streams.get(this);
      if (stream === undefined) return Promise.reject(new TypeError("Illegal invocation"));
      if (stream.writer !== undefined) return Promise.reject(new TypeError("The stream is locked"));
      if (closeQueuedOrInFlight(stream)) return Promise.reject(new TypeError("The stream is closing"));
      return close(stream);
    }

    getWriter() {
      return check(streams, this).realm.writer(this);
    }
  }

  // What another realm's methods make for a stream of this one.
  const realm = {
    writer: (streamObject) => new WritableStreamDefaultWriter(streamObject),
    send: (streamObject) => bindings.sendWritableStream(streamObject),
  };

  for (const [constructor, tag] of [
    [WritableStream, "WritableStream"],
    [WritableStreamDefaultController, "WritableStreamDefaultController"],
    [WritableStreamDefaultWriter, "WritableStreamDefaultWriter"],
  ]) {
    Object.defineProperty(constructor.prototype, Symbol.toStringTag, { value: tag, configurable: true });
  }

  // For ReadableStream's pipeTo(): a destination's state, and writing, closing, and aborting
  // through its writer.
  bindings.writableStreamState = (object) => streams.get(object);
  bindings.acquireWriter = (object) => writers.get(new WritableStreamDefaultWriter(object));
  bindings.writerWrite = write;
  bindings.writerRelease = release;
  bindings.writableAbort = abort;
  bindings.writableClose = close;
  bindings.writableCloseQueuedOrInFlight = closeQueuedOrInFlight;

  bindings.expose("WritableStream", WritableStream);
  bindings.expose("WritableStreamDefaultController", WritableStreamDefaultController);
  bindings.expose("WritableStreamDefaultWriter", WritableStreamDefaultWriter);
})
