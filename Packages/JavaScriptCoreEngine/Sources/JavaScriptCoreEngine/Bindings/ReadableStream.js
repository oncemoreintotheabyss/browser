// ReadableStream with its default controller and reader, tee(), and async iteration. A
// "bytes" stream's controller, BYOB reader, and tee are ReadableByteStream.js's, through
// bindings.readableStreams. pipeTo() and pipeThrough() write to a WritableStream, from
// WritableStream.js.
// Every realm of the agent shares the records, so a method of one realm works on another
// realm's stream; a stream's readers and tee branches are made in the stream's own realm.
// https://streams.spec.whatwg.org/#rs-class
(function (native, bindings) {
  "use strict";

  const streams = bindings.sharedWeakMap("readableStreams");
  const controllers = bindings.sharedWeakMap("readableStreamDefaultControllers");
  const readers = bindings.sharedWeakMap("readableStreamReaders");
  const making = Symbol("making a stream object");
  // Calls a page's function without looking up its own call or apply, which a page may
  // replace.
  const apply = Reflect.apply;
  const { react } = bindings;
  const { Promise } = globalThis;
  // The name of a typed array's type, of whatever realm it is.
  const typedArrayName =
    Object.getOwnPropertyDescriptor(Object.getPrototypeOf(Uint8Array.prototype), Symbol.toStringTag).get;

  function check(map, object) {
    const found = map.get(object);
    if (found === undefined) throw new TypeError("Illegal invocation");
    return found;
  }

  function deferred() {
    const result = {};
    result.promise = new Promise((resolve, reject) => {
      result.resolve = resolve;
      result.reject = reject;
    });
    return result;
  }

  function handled(promise) {
    react(promise, undefined, () => {});
    return promise;
  }

  const isObject = (value) => (typeof value === "object" && value !== null) || typeof value === "function";

  // A reader's pending requests: read requests for a default reader, read-into requests for a
  // BYOB reader.
  const pendingRequests = (reader) => (reader.isBYOB ? reader.readIntoRequests : reader.readRequests);

  // What read() gives. The method that answers a read request makes it, so it is an object of
  // that method's realm, which may not be the reader's.
  // https://streams.spec.whatwg.org/#dictdef-readablestreamreadresult
  const readResult = (value, done) => ({ value, done });

  // https://streams.spec.whatwg.org/#readable-stream-close
  function close(stream) {
    stream.state = "closed";
    const reader = stream.reader;
    if (reader === undefined) return;
    reader.closed.resolve(undefined);
    if (reader.isBYOB) return;
    const requests = reader.readRequests.splice(0);
    for (const request of requests) request.close(readResult);
  }

  // https://streams.spec.whatwg.org/#readable-stream-error
  function error(stream, reason) {
    stream.state = "errored";
    stream.storedError = reason;
    const reader = stream.reader;
    if (reader === undefined) return;
    reader.closed.reject(reason);
    handled(reader.closed.promise);
    const requests = pendingRequests(reader).splice(0);
    for (const request of requests) request.error(reason);
  }

  // https://streams.spec.whatwg.org/#readable-stream-cancel
  function cancel(stream, reason) {
    stream.disturbed = true;
    if (stream.state === "closed") return Promise.resolve(undefined);
    if (stream.state === "errored") return Promise.reject(stream.storedError);
    close(stream);
    const reader = stream.reader;
    if (reader !== undefined && reader.isBYOB) {
      const requests = reader.readIntoRequests.splice(0);
      for (const request of requests) request.close(undefined);
    }
    return react(stream.controller.cancelSteps(reason), () => undefined);
  }

  function clearAlgorithms(controller) {
    controller.pullAlgorithm = () => Promise.resolve();
    controller.cancelAlgorithm = () => Promise.resolve();
    controller.sizeAlgorithm = () => 1;
  }

  const canCloseOrEnqueue = (controller) =>
    !controller.closeRequested && controller.stream.state === "readable";

  function desiredSize(controller) {
    const { state } = controller.stream;
    if (state === "errored") return null;
    if (state === "closed") return 0;
    return controller.highWaterMark - controller.queueTotalSize;
  }

  function controllerError(controller, reason) {
    if (controller.stream.state !== "readable") return;
    controller.queue = [];
    controller.queueTotalSize = 0;
    clearAlgorithms(controller);
    error(controller.stream, reason);
  }

  // https://streams.spec.whatwg.org/#readable-stream-default-controller-call-pull-if-needed
  function callPullIfNeeded(controller) {
    const stream = controller.stream;
    if (!canCloseOrEnqueue(controller) || !controller.started) return;
    const waiting = stream.reader !== undefined && stream.reader.readRequests.length > 0;
    if (!waiting && !(desiredSize(controller) > 0)) return;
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

  function controllerClose(controller) {
    if (!canCloseOrEnqueue(controller)) return;
    controller.closeRequested = true;
    if (controller.queue.length === 0) {
      clearAlgorithms(controller);
      close(controller.stream);
    }
  }

  function controllerEnqueue(controller, chunk) {
    if (!canCloseOrEnqueue(controller)) return;
    const stream = controller.stream;
    if (stream.reader !== undefined && stream.reader.readRequests.length > 0) {
      stream.reader.readRequests.shift().chunk(chunk, readResult);
    } else {
      let size;
      try {
        size = Number(controller.sizeAlgorithm(chunk));
        if (!(size >= 0) || size === Infinity) throw new RangeError("Invalid chunk size");
      } catch (reason) {
        controllerError(controller, reason);
        throw reason;
      }
      controller.queue.push({ chunk, size });
      controller.queueTotalSize += size;
    }
    callPullIfNeeded(controller);
  }

  // https://streams.spec.whatwg.org/#rs-default-controller-private-pull
  function pullSteps(controller, request) {
    const stream = controller.stream;
    if (controller.queue.length > 0) {
      const { chunk, size } = controller.queue.shift();
      controller.queueTotalSize = Math.max(0, controller.queueTotalSize - size);
      if (controller.closeRequested && controller.queue.length === 0) {
        clearAlgorithms(controller);
        close(stream);
      } else {
        callPullIfNeeded(controller);
      }
      request.chunk(chunk);
    } else {
      stream.reader.readRequests.push(request);
      callPullIfNeeded(controller);
    }
  }

  // https://streams.spec.whatwg.org/#rs-default-controller-private-cancel
  function cancelSteps(controller, reason) {
    controller.queue = [];
    controller.queueTotalSize = 0;
    const result = controller.cancelAlgorithm(reason);
    clearAlgorithms(controller);
    return result;
  }

  // https://streams.spec.whatwg.org/#readable-stream-default-reader-read
  function read(reader, request) {
    const stream = reader.stream;
    stream.disturbed = true;
    if (stream.state === "closed") {
      request.close();
    } else if (stream.state === "errored") {
      request.error(stream.storedError);
    } else {
      stream.controller.pullSteps(request);
    }
  }

  function readPromise(reader) {
    const result = deferred();
    read(reader, {
      chunk: (value, makeResult = readResult) => result.resolve(makeResult(value, false)),
      close: (makeResult = readResult) => result.resolve(makeResult(undefined, true)),
      error: (reason) => result.reject(reason),
    });
    return result.promise;
  }

  // https://streams.spec.whatwg.org/#readable-stream-reader-generic-release, then erroring the
  // reader's pending requests as releasing a default or BYOB reader does.
  // https://streams.spec.whatwg.org/#abstract-opdef-readablestreamdefaultreaderrelease
  function release(reader) {
    const stream = reader.stream;
    const reason = new TypeError("The reader's lock was released");
    if (stream.state === "readable") {
      reader.closed.reject(reason);
    } else {
      reader.closed = deferred();
      reader.closed.reject(reason);
    }
    handled(reader.closed.promise);
    stream.controller.releaseSteps();
    stream.reader = undefined;
    reader.stream = undefined;
    const requests = pendingRequests(reader).splice(0);
    for (const request of requests) request.error(reason);
  }

  // What another realm's methods make for a stream of this one.
  const realm = {
    defaultReader: (streamObject) => new ReadableStreamDefaultReader(streamObject),
    byobReader: (streamObject) => new bindings.interfaces.ReadableStreamBYOBReader(streamObject),
    tee: (streamObject, cloneForBranch2) =>
      (streams.get(streamObject).controller.isByteController
        ? bindings.byteStreamTee(streamObject) : tee(streamObject, cloneForBranch2)),
    send: (streamObject) => bindings.sendReadableStream(streamObject),
  };

  const acquireReader = (streamObject) => check(streams, streamObject).realm.defaultReader(streamObject);

  class ReadableStreamDefaultController {
    constructor(token = undefined) {
      if (token !== making) throw new TypeError("Illegal constructor");
    }
    get desiredSize() { return desiredSize(check(controllers, this)); }
    close() {
      const controller = check(controllers, this);
      if (!canCloseOrEnqueue(controller)) throw new TypeError("The stream cannot be closed");
      controllerClose(controller);
    }
    enqueue(chunk = undefined) {
      const controller = check(controllers, this);
      if (!canCloseOrEnqueue(controller)) throw new TypeError("The stream cannot be enqueued to");
      controllerEnqueue(controller, chunk);
    }
    error(reason = undefined) {
      controllerError(check(controllers, this), reason);
    }
  }

  // A default reader's record, or undefined for any other object.
  const defaultReaderOf = (object) => {
    const reader = readers.get(object);
    return reader !== undefined && !reader.isBYOB ? reader : undefined;
  };

  function checkDefaultReader(object) {
    const reader = defaultReaderOf(object);
    if (reader === undefined) throw new TypeError("Illegal invocation");
    return reader;
  }

  class ReadableStreamDefaultReader {
    constructor(streamObject) {
      const stream = check(streams, streamObject);
      if (stream.reader !== undefined) throw new TypeError("The stream is locked");
      const reader = { stream, isBYOB: false, readRequests: [], closed: deferred() };
      stream.reader = reader;
      if (stream.state === "closed") reader.closed.resolve(undefined);
      if (stream.state === "errored") {
        reader.closed.reject(stream.storedError);
        handled(reader.closed.promise);
      }
      readers.set(this, reader);
    }

    // A promise attribute's getter rejects for a wrong this, as Web IDL has it.
    get closed() { return defaultReaderOf(this)?.closed.promise ?? Promise.reject(new TypeError("Illegal invocation")); }

    read() {
      const reader = defaultReaderOf(this);
      if (reader === undefined) return Promise.reject(new TypeError("Illegal invocation"));
      if (reader.stream === undefined) return Promise.reject(new TypeError("The reader is released"));
      return readPromise(reader);
    }

    releaseLock() {
      const reader = checkDefaultReader(this);
      if (reader.stream !== undefined) release(reader);
    }

    cancel(reason = undefined) {
      const reader = defaultReaderOf(this);
      if (reader === undefined) return Promise.reject(new TypeError("Illegal invocation"));
      if (reader.stream === undefined) return Promise.reject(new TypeError("The reader is released"));
      return cancel(reader.stream, reason);
    }
  }

  // A QueuingStrategy converted as Web IDL converts a dictionary, its members in order:
  // highWaterMark as an unrestricted double, size as a callback function.
  // https://streams.spec.whatwg.org/#dictdef-queuingstrategy
  function convertStrategy(strategy) {
    if (strategy !== undefined && strategy !== null && !isObject(strategy)) {
      throw new TypeError("The strategy must be an object");
    }
    const highWaterMarkValue = strategy?.highWaterMark;
    const highWaterMark = highWaterMarkValue === undefined ? undefined : +highWaterMarkValue;
    const size = strategy?.size;
    if (size !== undefined && typeof size !== "function") throw new TypeError("size must be a function");
    return { highWaterMark, size };
  }

  // The size and high-water mark a converted QueuingStrategy gives.
  // https://streams.spec.whatwg.org/#validate-and-normalize-high-water-mark
  // https://streams.spec.whatwg.org/#make-size-algorithm-from-size-function
  function extractStrategy(converted, fallback) {
    const highWaterMark = converted.highWaterMark ?? fallback;
    if (Number.isNaN(highWaterMark) || highWaterMark < 0) throw new RangeError("Invalid highWaterMark");
    const size = converted.size;
    return { highWaterMark, size: size === undefined ? () => 1 : (chunk) => size(chunk) };
  }

  // The size and high-water mark a QueuingStrategy gives.
  function strategyOf(strategy, fallback) {
    return extractStrategy(convertStrategy(strategy), fallback);
  }

  function method(source, name) {
    const value = source[name];
    if (value === undefined) return undefined;
    if (typeof value !== "function") throw new TypeError(`${name} must be a function`);
    return value;
  }

  // https://streams.spec.whatwg.org/#initialize-readable-stream
  function initialize(object) {
    const stream = { realm, state: "readable", reader: undefined, storedError: undefined, disturbed: false };
    streams.set(object, stream);
    return stream;
  }

  class ReadableStream {
    // https://streams.spec.whatwg.org/#rs-constructor
    constructor(underlyingSource = undefined, strategy = undefined) {
      // Web IDL converts the strategy; the steps convert the source after it, and an
      // `object` argument is never null.
      const convertedStrategy = convertStrategy(strategy);
      if (underlyingSource !== undefined && !isObject(underlyingSource)) {
        throw new TypeError("The underlying source must be an object");
      }
      const source = underlyingSource ?? { __proto__: null };
      const autoAllocateChunkSize = bindings.autoAllocateChunkSize(source.autoAllocateChunkSize);
      const cancelMethod = method(source, "cancel");
      const pullMethod = method(source, "pull");
      const startMethod = method(source, "start");
      const type = source.type === undefined ? undefined : `${source.type}`;
      if (type !== undefined && type !== "bytes") throw new TypeError(`"${type}" is not a stream type`);
      const stream = initialize(this);
      if (type === "bytes") {
        if (convertedStrategy.size !== undefined) throw new RangeError("A byte stream has no size");
        const { highWaterMark } = extractStrategy(convertedStrategy, 0);
        bindings.setUpByteStreamFromSource(stream, source, {
          cancelMethod, pullMethod, startMethod, highWaterMark, autoAllocateChunkSize,
        });
        return;
      }
      const { highWaterMark, size } = extractStrategy(convertedStrategy, 1);
      const controllerObject = new ReadableStreamDefaultController(making);
      const controller = {
        isByteController: false,
        stream, queue: [], queueTotalSize: 0, started: false, closeRequested: false,
        pullAgain: false, pulling: false, highWaterMark, sizeAlgorithm: size,
        pullAlgorithm: () => {
          if (pullMethod === undefined) return Promise.resolve();
          try {
            return Promise.resolve(apply(pullMethod, source, [controllerObject]));
          } catch (reason) {
            return Promise.reject(reason);
          }
        },
        cancelAlgorithm: (reason) => {
          if (cancelMethod === undefined) return Promise.resolve();
          try {
            return Promise.resolve(apply(cancelMethod, source, [reason]));
          } catch (thrown) {
            return Promise.reject(thrown);
          }
        },
        pullSteps: (request) => pullSteps(controller, request),
        cancelSteps: (reason) => cancelSteps(controller, reason),
        releaseSteps: () => {},
      };
      stream.controller = controller;
      controllers.set(controllerObject, controller);
      const started = startMethod === undefined ? undefined : apply(startMethod, source, [controllerObject]);
      // "A promise resolved with" the result: a new promise, which adopts a promise two
      // microtasks later, where Promise.resolve() would hand the same promise back.
      // https://webidl.spec.whatwg.org/#a-promise-resolved-with
      react(new Promise((resolve) => resolve(started)), () => {
        controller.started = true;
        callPullIfNeeded(controller);
      }, (reason) => controllerError(controller, reason));
    }

    // https://streams.spec.whatwg.org/#rs-from
    static from(asyncIterable) {
      return fromIterable(asyncIterable);
    }

    get locked() { return check(streams, this).reader !== undefined; }

    cancel(reason = undefined) {
      const stream = streams.get(this);
      if (stream === undefined) return Promise.reject(new TypeError("Illegal invocation"));
      if (stream.reader !== undefined) return Promise.reject(new TypeError("The stream is locked"));
      return cancel(stream, reason);
    }

    getReader(options = undefined) {
      const stream = check(streams, this);
      if (options !== undefined && options !== null && !isObject(options)) {
        throw new TypeError("The options must be an object");
      }
      const mode = options?.mode;
      if (mode === undefined) return acquireReader(this);
      if (`${mode}` !== "byob") throw new TypeError(`"${mode}" is not a reader mode`);
      return stream.realm.byobReader(this);
    }

    // https://streams.spec.whatwg.org/#rs-pipe-through
    pipeThrough(transform, options = undefined) {
      check(streams, this);
      // The ReadableWritablePair dictionary's members, converted in order.
      if (transform !== undefined && transform !== null && !isObject(transform)) {
        throw new TypeError("The transform must be an object");
      }
      const readable = transform?.readable;
      if (!streams.has(readable)) throw new TypeError("The readable is not a ReadableStream");
      const writable = transform.writable;
      const destination = bindings.writableStreamState(writable);
      if (destination === undefined) throw new TypeError("The writable is not a WritableStream");
      const options_ = pipeOptions(options);
      if (this.locked) throw new TypeError("The stream is locked");
      if (destination.writer !== undefined) throw new TypeError("The writable is locked");
      handled(pipe(this, writable, options_));
      return readable;
    }

    // https://streams.spec.whatwg.org/#rs-pipe-to
    pipeTo(destinationObject, options = undefined) {
      const stream = streams.get(this);
      if (stream === undefined) return Promise.reject(new TypeError("Illegal invocation"));
      const destination = bindings.writableStreamState(destinationObject);
      if (destination === undefined) return Promise.reject(new TypeError("The destination is not a WritableStream"));
      let options_;
      try {
        options_ = pipeOptions(options);
      } catch (reason) {
        return Promise.reject(reason);
      }
      if (stream.reader !== undefined) return Promise.reject(new TypeError("The stream is locked"));
      if (destination.writer !== undefined) return Promise.reject(new TypeError("The destination is locked"));
      return pipe(this, destinationObject, options_);
    }

    // https://streams.spec.whatwg.org/#readable-stream-tee
    tee() {
      return check(streams, this).realm.tee(this, false);
    }

    values(options = undefined) {
      const preventCancel = Boolean(options?.preventCancel);
      const reader = readers.get(acquireReader(this));
      const iterator = Object.create(asyncIteratorPrototype);
      iterations.set(iterator, { reader, preventCancel, done: false });
      return iterator;
    }
  }
  Object.defineProperty(ReadableStream.prototype, Symbol.asyncIterator, {
    value: ReadableStream.prototype.values, writable: true, configurable: true,
  });

  // https://tc39.es/ecma262/#sec-getmethod
  function getMethod(object, key) {
    const value = object[key];
    if (value === undefined || value === null) return undefined;
    if (typeof value !== "function") throw new TypeError(`${String(key)} must be a function`);
    return value;
  }

  function iteratorRecord(object, method) {
    const iterator = apply(method, object, []);
    if (!isObject(iterator)) throw new TypeError("The iterator must be an object");
    return { iterator, next: iterator.next };
  }

  // https://tc39.es/ecma262/#sec-createasyncfromsynciterator
  function asyncFromSync(record) {
    const continuing = (step) => {
      try {
        const result = step();
        if (!isObject(result)) throw new TypeError("The iterator result must be an object");
        const done = Boolean(result.done);
        return react(Promise.resolve(result.value), (value) => ({ value, done }));
      } catch (reason) {
        return Promise.reject(reason);
      }
    };
    const iterator = {
      next: () => continuing(() => apply(record.next, record.iterator, [])),
      return: (value) => continuing(() => {
        const method = getMethod(record.iterator, "return");
        return method === undefined ? { value, done: true } : apply(method, record.iterator, [value]);
      }),
    };
    return { iterator, next: iterator.next };
  }

  // https://tc39.es/ecma262/#sec-getiterator with kind async
  function asyncIteratorRecord(iterable) {
    const method = getMethod(iterable, Symbol.asyncIterator);
    if (method !== undefined) return iteratorRecord(iterable, method);
    const syncMethod = getMethod(iterable, Symbol.iterator);
    if (syncMethod === undefined) throw new TypeError("The object is not iterable");
    return asyncFromSync(iteratorRecord(iterable, syncMethod));
  }

  // https://streams.spec.whatwg.org/#readable-stream-from-iterable
  // from() takes an async_iterable<any>, so a primitive such as a string throws.
  function fromIterable(asyncIterable) {
    if (!isObject(asyncIterable)) throw new TypeError("The iterable must be an object");
    const record = asyncIteratorRecord(asyncIterable);
    const source = {
      __proto__: null,
      pull(controllerObject) {
        const controller = controllers.get(controllerObject);
        return react(Promise.resolve(apply(record.next, record.iterator, [])), (result) => {
          if (!isObject(result)) throw new TypeError("The iterator result must be an object");
          if (result.done) controllerClose(controller);
          else controllerEnqueue(controller, result.value);
        });
      },
      cancel(reason) {
        const method = getMethod(record.iterator, "return");
        if (method === undefined) return undefined;
        return react(Promise.resolve(apply(method, record.iterator, [reason])), (result) => {
          if (!isObject(result)) throw new TypeError("The iterator's return() must give an object");
        });
      },
    };
    return new ReadableStream(source, { __proto__: null, highWaterMark: 0 });
  }

  // A promise resolved once every one of `promises` is, as Promise.all() gives without its
  // call of each one's `then`.
  // https://webidl.spec.whatwg.org/#waiting-for-all-promise
  function waitForAll(promises) {
    const all = deferred();
    let pending = promises.length;
    if (pending === 0) all.resolve(undefined);
    for (const promise of promises) {
      react(promise, () => {
        pending -= 1;
        if (pending === 0) all.resolve(undefined);
      }, all.reject);
    }
    return all.promise;
  }

  // https://streams.spec.whatwg.org/#dictdef-streampipeoptions
  function pipeOptions(options) {
    if (options !== undefined && options !== null && !isObject(options)) {
      throw new TypeError("The options must be an object");
    }
    const preventAbort = Boolean(options?.preventAbort);
    const preventCancel = Boolean(options?.preventCancel);
    const preventClose = Boolean(options?.preventClose);
    const signal = options?.signal;
    if (signal !== undefined && !bindings.isAbortSignal(signal)) {
      throw new TypeError("The signal must be an AbortSignal");
    }
    return { preventAbort, preventCancel, preventClose, signal };
  }

  // https://streams.spec.whatwg.org/#readable-stream-pipe-to
  function pipe(sourceObject, destinationObject, options) {
    const { preventAbort, preventCancel, preventClose, signal } = options;
    const source = streams.get(sourceObject);
    const destination = bindings.writableStreamState(destinationObject);
    const reader = readers.get(acquireReader(sourceObject));
    const writer = bindings.acquireWriter(destinationObject);
    source.disturbed = true;
    const result = deferred();
    let shuttingDown = false;
    let currentWrite = Promise.resolve();

    const waitForWrites = () => {
      const write = currentWrite;
      return react(write, () => (write === currentWrite ? undefined : waitForWrites()));
    };
    const finalize = (isError, reason) => {
      bindings.writerRelease(writer);
      release(reader);
      if (isError) result.reject(reason);
      else result.resolve(undefined);
    };
    const destinationWritable = () =>
      destination.state === "writable" && !bindings.writableCloseQueuedOrInFlight(destination);
    const shutdown = (action, isError = false, reason = undefined) => {
      if (shuttingDown) return;
      shuttingDown = true;
      const act = () => {
        if (action === undefined) {
          finalize(isError, reason);
          return;
        }
        react(action(), () => finalize(isError, reason), (thrown) => finalize(true, thrown));
      };
      if (destinationWritable()) react(waitForWrites(), act);
      else act();
    };

    const sourceErrored = (reason) => {
      if (preventAbort) shutdown(undefined, true, reason);
      else shutdown(() => bindings.writableAbort(destination, reason), true, reason);
    };
    const destinationErrored = (reason) => {
      if (preventCancel) shutdown(undefined, true, reason);
      else shutdown(() => cancel(source, reason), true, reason);
    };
    const sourceClosed = () => {
      if (preventClose) {
        shutdown();
        return;
      }
      shutdown(() => {
        if (bindings.writableCloseQueuedOrInFlight(destination) || destination.state === "closed") {
          return Promise.resolve();
        }
        if (destination.state === "errored") return Promise.reject(destination.storedError);
        return bindings.writableClose(destination);
      });
    };
    const destinationClosed = () => {
      const reason = new TypeError("The destination is closing or closed");
      if (preventCancel) shutdown(undefined, true, reason);
      else shutdown(() => cancel(source, reason), true, reason);
    };

    if (signal !== undefined) {
      const abortAlgorithm = () => {
        const reason = signal.reason;
        shutdown(() => {
          const actions = [];
          if (!preventAbort && destination.state === "writable") {
            actions.push(bindings.writableAbort(destination, reason));
          }
          if (!preventCancel && source.state === "readable") actions.push(cancel(source, reason));
          return waitForAll(actions);
        }, true, reason);
      };
      if (signal.aborted) {
        abortAlgorithm();
        return result.promise;
      }
      bindings.addAbortAlgorithm(signal, abortAlgorithm);
    }

    react(reader.closed.promise, () => { if (!shuttingDown) sourceClosed(); },
      (reason) => { if (!shuttingDown) sourceErrored(reason); });
    react(writer.closed.promise, undefined, (reason) => { if (!shuttingDown) destinationErrored(reason); });

    if (source.state === "errored") sourceErrored(source.storedError);
    else if (destination.state === "errored" || destination.state === "erroring") destinationErrored(destination.storedError);
    else if (source.state === "closed") sourceClosed();
    else if (!destinationWritable()) destinationClosed();

    const readChunk = () => {
      if (shuttingDown) return;
      read(reader, {
        // A chunk an enqueue() hands a pending read is written a microtask later, so the
        // enqueue() never calls the sink's write() itself, as a read through a promise
        // would. A shutdown only waits for read chunks to be written while the destination
        // is writable; otherwise it may have released the writer already.
        chunk: (chunk) => {
          queueMicrotask(() => {
            if (shuttingDown && !destinationWritable()) return;
            currentWrite = react(bindings.writerWrite(writer, chunk), undefined, () => {});
            step();
          });
        },
        close: () => {},
        error: () => {},
      });
    };
    // Reads at once while the destination has room, so that a source piped in the task that
    // made it has the pipe's read waiting when it starts, and is pulled once, not twice.
    const step = () => {
      if (destinationWritable() && !destination.backpressure) readChunk();
      else react(writer.ready.promise, readChunk, () => {});
    };
    step();
    return result.promise;
  }

  // A copy of a buffer source chunk, as structured cloning makes one; other chunks as they are.
  // https://html.spec.whatwg.org/multipage/structured-data.html#structuredclone
  function cloneChunk(chunk) {
    if (bindings.isArrayBuffer(chunk)) return chunk.slice(0);
    if (chunk instanceof DataView) return new DataView(chunk.buffer.slice(0), chunk.byteOffset, chunk.byteLength);
    if (ArrayBuffer.isView(chunk)) return new chunk.constructor(chunk.buffer.slice(0), chunk.byteOffset, chunk.length);
    return chunk;
  }

  // https://streams.spec.whatwg.org/#readable-stream-default-tee
  function tee(streamObject, cloneForBranch2) {
    const stream = streams.get(streamObject);
    const reader = readers.get(acquireReader(streamObject));
    let reading = false;
    let readAgain = false;
    const canceled = [false, false];
    const reasons = [undefined, undefined];
    const cancelPromise = deferred();
    const branches = [];
    const pull = () => {
      if (reading) {
        readAgain = true;
        return Promise.resolve();
      }
      reading = true;
      read(reader, {
        chunk: (chunk) => {
          queueMicrotask(() => {
            readAgain = false;
            branches.forEach((branch, index) => {
              const value = index === 1 && cloneForBranch2 ? cloneChunk(chunk) : chunk;
              if (!canceled[index]) controllerEnqueue(streams.get(branch).controller, value);
            });
            reading = false;
            if (readAgain) pull();
          });
        },
        close: () => {
          reading = false;
          branches.forEach((branch, index) => {
            if (!canceled[index]) controllerClose(streams.get(branch).controller);
          });
          if (!canceled[0] || !canceled[1]) cancelPromise.resolve(undefined);
        },
        error: () => { reading = false; },
      });
      return Promise.resolve();
    };
    const cancelBranch = (index) => (reason) => {
      canceled[index] = true;
      reasons[index] = reason;
      if (canceled[1 - index]) cancelPromise.resolve(cancel(stream, reasons));
      return cancelPromise.promise;
    };
    // Each branch with the high-water mark of 1 that CreateReadableStream gives, so that it
    // pulls a chunk before anyone reads it.
    branches.push(new ReadableStream({ __proto__: null, pull, cancel: cancelBranch(0) }));
    branches.push(new ReadableStream({ __proto__: null, pull, cancel: cancelBranch(1) }));
    react(reader.closed.promise, undefined, (reason) => {
      branches.forEach((branch) => controllerError(streams.get(branch).controller, reason));
      if (!canceled[0] || !canceled[1]) cancelPromise.resolve(undefined);
    });
    return branches;
  }
  bindings.teeForClone = (streamObject) => streams.get(streamObject).realm.tee(streamObject, true);

  // https://streams.spec.whatwg.org/#rs-asynciterator
  const iterations = bindings.sharedWeakMap("readableStreamIterations");
  // https://streams.spec.whatwg.org/#ref-for-dfn-get-the-next-iteration-result
  function nextIterationResult(iteration) {
    return react(readPromise(iteration.reader), (result) => {
      if (result.done) release(iteration.reader);
      return result;
    }, (reason) => {
      release(iteration.reader);
      throw reason;
    });
  }

  // https://streams.spec.whatwg.org/#ref-for-asynchronous-iterator-return
  function iterationReturn(iteration, value) {
    const { reader } = iteration;
    if (reader.stream === undefined) return Promise.resolve(undefined);
    if (iteration.preventCancel) {
      release(reader);
      return Promise.resolve(undefined);
    }
    const result = cancel(reader.stream, value);
    release(reader);
    return result;
  }

  // https://webidl.spec.whatwg.org/#es-asynchronous-iterator-prototype-object: each call waits
  // for the one before it to settle (the iterator's ongoing promise).
  const asyncIteratorPrototype = Object.setPrototypeOf({
    next() {
      const iteration = iterations.get(this);
      if (iteration === undefined) return Promise.reject(new TypeError("Illegal invocation"));
      const nextSteps = () => {
        if (iteration.done) return Promise.resolve({ value: undefined, done: true });
        return react(nextIterationResult(iteration), (result) => {
          iteration.ongoing = undefined;
          if (result.done) iteration.done = true;
          return result;
        }, (reason) => {
          iteration.ongoing = undefined;
          iteration.done = true;
          throw reason;
        });
      };
      const ongoing = iteration.ongoing;
      iteration.ongoing = ongoing === undefined ? nextSteps() : react(ongoing, nextSteps, nextSteps);
      return iteration.ongoing;
    },
    return(value) {
      const iteration = iterations.get(this);
      if (iteration === undefined) return Promise.reject(new TypeError("Illegal invocation"));
      const returnSteps = () => {
        if (iteration.done) return Promise.resolve(undefined);
        iteration.done = true;
        return iterationReturn(iteration, value);
      };
      const ongoing = iteration.ongoing;
      iteration.ongoing = ongoing === undefined ? returnSteps() : react(ongoing, returnSteps, returnSteps);
      return react(iteration.ongoing, () => ({ value, done: true }));
    },
  }, Object.getPrototypeOf(Object.getPrototypeOf(async function* () {}).prototype));

  for (const [constructor, tag] of [
    [ReadableStream, "ReadableStream"],
    [ReadableStreamDefaultController, "ReadableStreamDefaultController"],
    [ReadableStreamDefaultReader, "ReadableStreamDefaultReader"],
  ]) {
    Object.defineProperty(constructor.prototype, Symbol.toStringTag, { value: tag, configurable: true });
  }

  // For the Body mixin: whether a stream is one, is locked or disturbed, a stream of some
  // bytes, reading one whole, and a stream that reads another.
  bindings.queuingStrategy = strategyOf;
  bindings.convertQueuingStrategy = convertStrategy;
  bindings.extractQueuingStrategy = extractStrategy;
  bindings.isReadableStream = (object) => streams.has(object);
  bindings.isStreamLocked = (object) => streams.get(object).reader !== undefined;
  bindings.isStreamDisturbed = (object) => streams.get(object).disturbed;
  bindings.streamOfBytes = function (bytes) {
    return new ReadableStream({
      __proto__: null,
      type: "bytes",
      start(controller) {
        if (bytes.length > 0) controller.enqueue(bytes.slice());
        controller.close();
      },
    });
  };
  // Reads through read requests rather than promises of result objects, so that a page's
  // Object.prototype.then cannot step in.
  // Calls back with the bytes rather than resolving a promise with them, as a Uint8Array would
  // look up `then`.
  // https://fetch.spec.whatwg.org/#body-fully-read
  bindings.readWholeStream = function (object, success, failure) {
    const reader = readers.get(acquireReader(object));
    const chunks = [];
    const step = () => read(reader, {
      chunk: (value) => {
        if (!ArrayBuffer.isView(value) || apply(typedArrayName, value, []) !== "Uint8Array") {
          const reason = new TypeError("A body chunk must be a Uint8Array");
          cancel(reader.stream, reason);
          failure(reason);
          return;
        }
        chunks.push(value);
        queueMicrotask(step);
      },
      close: () => success(bindings.joinBytes(chunks)),
      error: failure,
    });
    step();
  };
  bindings.proxyStream = function (object) {
    const reader = readers.get(acquireReader(object));
    return new ReadableStream({
      __proto__: null,
      pull(controller) {
        const pulled = deferred();
        read(reader, {
          chunk: (value) => { controller.enqueue(value); pulled.resolve(); },
          close: () => { controller.close(); pulled.resolve(); },
          error: (reason) => { controller.error(reason); pulled.resolve(); },
        });
        return pulled.promise;
      },
      cancel(reason) { return cancel(reader.stream, reason); },
    }, { __proto__: null, highWaterMark: 0 });
  };

  // For TransformStream and TransferredStreams.js: a pipe, a stream's state and stored error,
  // and whether its controller can close or enqueue and has backpressure.
  // https://streams.spec.whatwg.org/#readable-stream-default-controller-has-backpressure
  bindings.pipeStream = pipe;
  bindings.readableStreamState = (object) => streams.get(object);
  bindings.readableCanCloseOrEnqueue = (controllerObject) => canCloseOrEnqueue(controllers.get(controllerObject));
  bindings.readableHasBackpressure = function (controllerObject) {
    const controller = controllers.get(controllerObject);
    const stream = controller.stream;
    if (!canCloseOrEnqueue(controller) || !controller.started) return true;
    if (stream.reader !== undefined && stream.reader.readRequests.length > 0) return false;
    return !(desiredSize(controller) > 0);
  };

  // For ReadableByteStream.js: the stream and reader records, the algorithms every stream
  // shares, and a way to set up a stream with a controller of its own.
  bindings.readableStreams = {
    streams, readers, making, check, deferred, handled, isObject, method,
    close, error, cancel, read, release, readPromise, desiredSize, canCloseOrEnqueue,
    initialize,
    // A new ReadableStream, its record handed to setUp to give it a controller, as
    // CreateReadableByteStream makes one without running the constructor.
    create(setUp) {
      const object = Object.create(ReadableStream.prototype);
      setUp(initialize(object));
      return object;
    },
  };

  bindings.expose("ReadableStream", ReadableStream);
  bindings.expose("ReadableStreamDefaultController", ReadableStreamDefaultController);
  bindings.expose("ReadableStreamDefaultReader", ReadableStreamDefaultReader);
})
