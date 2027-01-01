// Streams as transferable objects: sending one locks it and pipes it through a pair of
// entangled ports, and the receiving realm gets a stream over the other port, the standard's
// "cross-realm transform" readable and writable. A chunk crosses as a structured clone in a
// message of its own, only once the receiving side asks for it.
// https://streams.spec.whatwg.org/#transferrable-streams
(function (native, bindings) {
  "use strict";

  const { react } = bindings;
  const { Promise } = globalThis;
  const pipeFreely = { preventAbort: false, preventCancel: false, preventClose: false, signal: undefined };

  // https://streams.spec.whatwg.org/#abstract-opdef-packandpostmessage
  function post(port, type, value) {
    const message = Object.create(null);
    message.type = type;
    message.value = value;
    bindings.postToMessagePort(port, message);
  }

  // Posts the message, or, when its value cannot be cloned, tells the other side why and
  // gives a rejected promise.
  // https://streams.spec.whatwg.org/#abstract-opdef-packandpostmessagehandlingerror
  function postHandlingError(port, type, value) {
    try {
      post(port, type, value);
      return Promise.resolve();
    } catch (reason) {
      try {
        post(port, "error", reason);
      } catch {
        // The reason cannot cross either: the other side hears nothing.
      }
      return Promise.reject(reason);
    }
  }

  // https://streams.spec.whatwg.org/#abstract-opdef-setupcrossrealmtransformreadable
  function readableOver(port) {
    let controller;
    const stream = new bindings.interfaces.ReadableStream({
      __proto__: null,
      start(given) { controller = given; },
      pull() { post(port, "pull", undefined); },
      cancel(reason) {
        const posted = postHandlingError(port, "error", reason);
        bindings.closeMessagePort(port);
        return posted;
      },
    }, { __proto__: null, highWaterMark: 0 });
    const listen = () => bindings.listenToMessagePort(port, ({ type, value }) => {
      if (type === "chunk") {
        controller.enqueue(value);
        return;
      }
      if (type === "close") controller.close();
      else controller.error(value);
      bindings.closeMessagePort(port);
    });
    return { stream, listen };
  }

  // https://streams.spec.whatwg.org/#abstract-opdef-setupcrossrealmtransformwritable
  function writableOver(port) {
    let controller;
    // Resolved when the other side asks for a chunk, or gives up.
    let allowWrite;
    let writeAllowed;
    const awaitPull = () => { writeAllowed = new Promise((resolve) => { allowWrite = resolve; }); };
    awaitPull();
    const stream = new bindings.interfaces.WritableStream({
      __proto__: null,
      start(given) { controller = given; },
      write(chunk) {
        return react(writeAllowed, () => {
          awaitPull();
          return react(postHandlingError(port, "chunk", chunk), undefined, (reason) => {
            bindings.closeMessagePort(port);
            throw reason;
          });
        });
      },
      close() {
        post(port, "close", undefined);
        bindings.closeMessagePort(port);
      },
      abort(reason) {
        const posted = postHandlingError(port, "error", reason);
        bindings.closeMessagePort(port);
        return posted;
      },
    });
    const listen = () => bindings.listenToMessagePort(port, ({ type, value }) => {
      if (type === "error") controller.error(value);
      allowWrite();
    });
    return { stream, listen };
  }

  const lockedError = (name) => bindings.makeDOMException("DataCloneError", `A locked ${name} cannot be transferred.`);

  // https://streams.spec.whatwg.org/#rs-transfer
  bindings.sendReadableStream = function (streamObject) {
    if (bindings.readableStreamState(streamObject).reader !== undefined) throw lockedError("ReadableStream");
    const [near, far] = bindings.entangledMessagePorts();
    const { stream, listen } = writableOver(near);
    listen();
    react(bindings.pipeStream(streamObject, stream, pipeFreely), undefined, () => {});
    return far;
  };

  // https://streams.spec.whatwg.org/#ws-transfer
  bindings.sendWritableStream = function (streamObject) {
    if (bindings.writableStreamState(streamObject).writer !== undefined) throw lockedError("WritableStream");
    const [near, far] = bindings.entangledMessagePorts();
    const { stream, listen } = readableOver(near);
    listen();
    react(bindings.pipeStream(stream, streamObject, pipeFreely), undefined, () => {});
    return far;
  };

  // A transform stream crosses as its two sides, its readable one first.
  // https://streams.spec.whatwg.org/#ts-transfer
  function sendTransformStream({ readable, writable }) {
    const readableState = bindings.readableStreamState(readable);
    const writableState = bindings.writableStreamState(writable);
    if (readableState.reader !== undefined || writableState.writer !== undefined) throw lockedError("TransformStream");
    return [readableState.realm.send(readable), writableState.realm.send(writable)];
  }

  // The transfer of a stream into this realm, or nothing for any other object: `object`, what
  // it becomes here, and `move()`, which locks the original and connects the two.
  bindings.streamTransfer = function (streamObject) {
    const readable = bindings.readableStreamState(streamObject);
    if (readable !== undefined) return transfer([readableOver], () => [readable.realm.send(streamObject)]);
    const writable = bindings.writableStreamState(streamObject);
    if (writable !== undefined) return transfer([writableOver], () => [writable.realm.send(streamObject)]);
    const transform = bindings.transformStreamState(streamObject);
    if (transform !== undefined) return transfer([readableOver, writableOver], () => sendTransformStream(transform));
    return undefined;
  };

  function transfer(makers, send) {
    const ports = makers.map(() => bindings.makeMessagePort());
    const sides = makers.map((make, index) => make(ports[index]));
    const [first, second] = sides;
    return {
      object: second === undefined ? first.stream : bindings.makeTransformStream(first.stream, second.stream),
      move() {
        send().forEach((sent, index) => {
          bindings.moveMessagePort(sent, ports[index]);
          sides[index].listen();
        });
      },
    };
  }
})
