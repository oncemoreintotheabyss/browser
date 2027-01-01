// TransformStream and its default controller: a writable side whose chunks a transformer
// turns into the readable side's, over a ReadableStream and a WritableStream made with
// algorithms of their own, as the standard's CreateReadableStream and CreateWritableStream.
// https://streams.spec.whatwg.org/#ts-class
(function (native, bindings) {
  "use strict";

  const streams = bindings.sharedWeakMap("transformStreams");
  const controllers = bindings.sharedWeakMap("transformStreamDefaultControllers");
  const making = Symbol("making a transform stream object");
  // Calls a page's function without looking up its own call or apply, which a page may
  // replace.
  const apply = Reflect.apply;
  const { react } = bindings;
  const { Promise } = globalThis;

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

  const readableState = (stream) => bindings.readableStreamState(stream.readable);
  const writableState = (stream) => bindings.writableStreamState(stream.writable);

  // https://streams.spec.whatwg.org/#transform-stream-set-backpressure
  function setBackpressure(stream, backpressure) {
    if (stream.backpressureChange !== undefined) stream.backpressureChange.resolve(undefined);
    stream.backpressureChange = deferred();
    stream.backpressure = backpressure;
  }

  // https://streams.spec.whatwg.org/#transform-stream-unblock-write
  function unblockWrite(stream) {
    if (stream.backpressure) setBackpressure(stream, false);
  }

  function clearAlgorithms(controller) {
    controller.transformAlgorithm = undefined;
    controller.flushAlgorithm = undefined;
    controller.cancelAlgorithm = undefined;
  }

  // https://streams.spec.whatwg.org/#transform-stream-error-writable-and-unblock-write
  function errorWritableAndUnblockWrite(stream, reason) {
    clearAlgorithms(stream.controller);
    stream.writableController.error(reason);
    unblockWrite(stream);
  }

  // https://streams.spec.whatwg.org/#transform-stream-error
  function error(stream, reason) {
    stream.readableController.error(reason);
    errorWritableAndUnblockWrite(stream, reason);
  }

  // https://streams.spec.whatwg.org/#transform-stream-default-controller-enqueue
  function enqueue(controller, chunk) {
    const stream = controller.stream;
    const readableController = stream.readableController;
    if (!bindings.readableCanCloseOrEnqueue(readableController)) {
      throw new TypeError("The readable side cannot be enqueued to");
    }
    try {
      readableController.enqueue(chunk);
    } catch (reason) {
      errorWritableAndUnblockWrite(stream, reason);
      throw readableState(stream).storedError;
    }
    const backpressure = bindings.readableHasBackpressure(readableController);
    if (backpressure !== stream.backpressure) setBackpressure(stream, true);
  }

  // https://streams.spec.whatwg.org/#transform-stream-default-controller-terminate
  function terminate(controller) {
    const stream = controller.stream;
    if (bindings.readableCanCloseOrEnqueue(stream.readableController)) stream.readableController.close();
    errorWritableAndUnblockWrite(stream, new TypeError("The transform stream was terminated"));
  }

  // https://streams.spec.whatwg.org/#transform-stream-default-controller-perform-transform
  function performTransform(controller, chunk) {
    return react(controller.transformAlgorithm(chunk), undefined, (reason) => {
      error(controller.stream, reason);
      throw reason;
    });
  }

  // https://streams.spec.whatwg.org/#transform-stream-default-sink-write-algorithm
  function sinkWrite(stream, chunk) {
    const controller = stream.controller;
    if (!stream.backpressure) return performTransform(controller, chunk);
    return react(stream.backpressureChange.promise, () => {
      const writable = writableState(stream);
      if (writable.state === "erroring") throw writable.storedError;
      return performTransform(controller, chunk);
    });
  }

  // Runs a finishing algorithm once (abort, close, or cancel), and settles the controller's
  // finish promise by how it went and by the other side's state.
  function finish(controller, start, fulfilled, rejected) {
    if (controller.finish !== undefined) return controller.finish.promise;
    controller.finish = deferred();
    const finishing = controller.finish;
    const result = start();
    clearAlgorithms(controller);
    react(result, () => fulfilled(finishing), (reason) => rejected(finishing, reason));
    return finishing.promise;
  }

  // https://streams.spec.whatwg.org/#transform-stream-default-sink-abort-algorithm
  function sinkAbort(stream, reason) {
    const controller = stream.controller;
    return finish(controller, () => controller.cancelAlgorithm(reason), (finishing) => {
      const readable = readableState(stream);
      if (readable.state === "errored") {
        finishing.reject(readable.storedError);
        return;
      }
      stream.readableController.error(reason);
      finishing.resolve(undefined);
    }, (finishing, thrown) => {
      stream.readableController.error(thrown);
      finishing.reject(thrown);
    });
  }

  // https://streams.spec.whatwg.org/#transform-stream-default-sink-close-algorithm
  function sinkClose(stream) {
    const controller = stream.controller;
    return finish(controller, () => controller.flushAlgorithm(), (finishing) => {
      const readable = readableState(stream);
      if (readable.state === "errored") {
        finishing.reject(readable.storedError);
        return;
      }
      if (bindings.readableCanCloseOrEnqueue(stream.readableController)) stream.readableController.close();
      finishing.resolve(undefined);
    }, (finishing, thrown) => {
      stream.readableController.error(thrown);
      finishing.reject(thrown);
    });
  }

  // https://streams.spec.whatwg.org/#transform-stream-default-source-cancel
  function sourceCancel(stream, reason) {
    const controller = stream.controller;
    return finish(controller, () => controller.cancelAlgorithm(reason), (finishing) => {
      const writable = writableState(stream);
      if (writable.state === "errored") {
        finishing.reject(writable.storedError);
        return;
      }
      stream.writableController.error(reason);
      unblockWrite(stream);
      finishing.resolve(undefined);
    }, (finishing, thrown) => {
      stream.writableController.error(thrown);
      unblockWrite(stream);
      finishing.reject(thrown);
    });
  }

  // https://streams.spec.whatwg.org/#transform-stream-default-source-pull
  function sourcePull(stream) {
    const change = stream.backpressureChange;
    setBackpressure(stream, false);
    return change.promise;
  }

  // https://streams.spec.whatwg.org/#initialize-transform-stream
  function initialize(stream, started, writableStrategy, readableStrategy) {
    stream.writable = new bindings.interfaces.WritableStream({
      __proto__: null,
      start(controller) {
        stream.writableController = controller;
        return started;
      },
      write: (chunk) => sinkWrite(stream, chunk),
      close: () => sinkClose(stream),
      abort: (reason) => sinkAbort(stream, reason),
    }, writableStrategy);
    stream.readable = new bindings.interfaces.ReadableStream({
      __proto__: null,
      start(controller) {
        stream.readableController = controller;
        return started;
      },
      pull: () => sourcePull(stream),
      cancel: (reason) => sourceCancel(stream, reason),
    }, readableStrategy);
    setBackpressure(stream, true);
  }

  // A transformer's method as an algorithm that returns a promise, or `fallback`. Web IDL
  // converts what the method returns to a Promise through a new promise's resolve function,
  // so a promise it returns is adopted two microtasks later; a throw rejects the new promise.
  // https://webidl.spec.whatwg.org/#js-promise
  function algorithm(transformer, method, fallback) {
    if (method === undefined) return fallback;
    return (...rest) => new Promise((resolve) => resolve(apply(method, transformer, rest)));
  }

  // https://streams.spec.whatwg.org/#set-up-transform-stream-default-controller-from-transformer
  function setUpController(stream, controllerObject, transformer, members) {
    const controller = controllers.get(controllerObject);
    controller.stream = stream;
    stream.controller = controller;
    const enqueueChunk = (chunk) => {
      try {
        enqueue(controller, chunk);
        return Promise.resolve();
      } catch (reason) {
        return Promise.reject(reason);
      }
    };
    controller.transformAlgorithm = algorithm(transformer, members.transform, enqueueChunk);
    const transform = controller.transformAlgorithm;
    controller.transformAlgorithm = (chunk) => transform(chunk, controllerObject);
    const flush = algorithm(transformer, members.flush, () => Promise.resolve());
    controller.flushAlgorithm = () => flush(controllerObject);
    controller.cancelAlgorithm = algorithm(transformer, members.cancel, () => Promise.resolve());
  }

  // The Transformer dictionary's members, read in order: each a function or absent.
  function transformerMembers(transformer) {
    const members = { __proto__: null };
    for (const name of ["cancel", "flush", "readableType", "start", "transform", "writableType"]) {
      const value = transformer[name];
      if (value === undefined) continue;
      if (name.endsWith("Type")) {
        members[name] = value;
        continue;
      }
      if (typeof value !== "function") throw new TypeError(`${name} must be a function`);
      members[name] = value;
    }
    return members;
  }

  // A QueuingStrategy argument as the IDL converts it: an object, or nothing.
  function strategyArgument(strategy) {
    if (strategy === undefined || strategy === null) return { __proto__: null };
    if (typeof strategy !== "object" && typeof strategy !== "function") {
      throw new TypeError("The strategy must be an object");
    }
    const { highWaterMark, size } = strategy;
    if (size !== undefined && typeof size !== "function") throw new TypeError("size must be a function");
    return { highWaterMark, size };
  }

  class TransformStreamDefaultController {
    constructor(token = undefined) {
      if (token !== making) throw new TypeError("Illegal constructor");
      controllers.set(this, { stream: undefined, finish: undefined });
    }
    get desiredSize() {
      const controller = check(controllers, this);
      return controller.stream.readableController.desiredSize;
    }
    enqueue(chunk = undefined) { enqueue(check(controllers, this), chunk); }
    error(reason = undefined) { error(check(controllers, this).stream, reason); }
    terminate() { terminate(check(controllers, this)); }
  }

  class TransformStream {
    // https://streams.spec.whatwg.org/#ts-constructor
    constructor(transformer = undefined, writableStrategy = undefined, readableStrategy = undefined) {
      if (transformer !== undefined && transformer !== null &&
          typeof transformer !== "object" && typeof transformer !== "function") {
        throw new TypeError("The transformer must be an object");
      }
      const writable = strategyArgument(writableStrategy);
      const readable = strategyArgument(readableStrategy);
      const members = transformerMembers(transformer ?? { __proto__: null });
      if (members.readableType !== undefined) throw new RangeError("A transform stream has no readable type");
      if (members.writableType !== undefined) throw new RangeError("A transform stream has no writable type");
      const readableQueuing = bindings.queuingStrategy(readable, 0);
      const writableQueuing = bindings.queuingStrategy(writable, 1);
      const started = deferred();
      const stream = { backpressure: undefined, backpressureChange: undefined, controller: undefined };
      streams.set(this, stream);
      initialize(stream, started.promise, writableQueuing, readableQueuing);
      const controllerObject = new TransformStreamDefaultController(making);
      setUpController(stream, controllerObject, transformer, members);
      if (members.start === undefined) {
        started.resolve(undefined);
        return;
      }
      started.resolve(apply(members.start, transformer, [controllerObject]));
    }

    get readable() { return check(streams, this).readable; }
    get writable() { return check(streams, this).writable; }
  }

  for (const [constructor, tag] of [
    [TransformStream, "TransformStream"],
    [TransformStreamDefaultController, "TransformStreamDefaultController"],
  ]) {
    Object.defineProperty(constructor.prototype, Symbol.toStringTag, { value: tag, configurable: true });
  }

  // For TransferredStreams.js: a transform stream's two sides, and one received over them,
  // which has no controller of its own.
  // https://streams.spec.whatwg.org/#ts-transfer
  bindings.transformStreamState = (object) => streams.get(object);
  bindings.makeTransformStream = function (readable, writable) {
    const object = Object.create(TransformStream.prototype);
    streams.set(object, { readable, writable });
    return object;
  };

  bindings.expose("TransformStream", TransformStream);
  bindings.expose("TransformStreamDefaultController", TransformStreamDefaultController);
})
