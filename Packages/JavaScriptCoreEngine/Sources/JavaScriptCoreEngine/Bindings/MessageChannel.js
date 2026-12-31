// MessageChannel and MessagePort: two entangled ports, each posting structured clones to the
// other, which fire as `message` events in tasks of the receiving port's realm once its port
// message queue is enabled, by start() or by setting onmessage. A message is cloned into
// the receiving port's realm when it is posted. A port a message transfers hands its
// entanglement and its queued messages to a new port in the realm the message is cloned into,
// and is detached. Every realm of the agent shares the ports' states, so a realm's clone can
// tell a port of another realm.
// https://html.spec.whatwg.org/multipage/web-messaging.html#message-channels
(function (native, bindings) {
  "use strict";

  const states = bindings.sharedWeakMap("messagePorts");
  const channels = new WeakMap();
  const making = Symbol("making a MessagePort");

  function state(port) {
    const found = states.get(port);
    if (found === undefined) throw new TypeError("Illegal invocation");
    return found;
  }

  const dataCloneError = (message) => bindings.makeDOMException("DataCloneError", message);

  // What a port of this realm needs of it: its clone, its tasks, and its events.
  const realm = {
    serialize: (value, list) => bindings.serializeWithTransfer(value, list),
    queueTask: (steps) => (bindings.queueTask === undefined ? steps() : bindings.queueTask(steps)),
    deliver(port, record) {
      const ports = record.transferred.filter((object) => states.has(object));
      const event = new bindings.interfaces.MessageEvent("message", { data: record.value, ports });
      port.dispatchEvent(bindings.trusted(event));
    },
  };

  // The second argument of postMessage(): a sequence<object> transfer list, or a
  // StructuredSerializeOptions dictionary with one.
  function transferListOf(value) {
    if (value === undefined || value === null) return [];
    if (typeof value !== "object" && typeof value !== "function") {
      throw new TypeError("The options must be an object");
    }
    const sequence = typeof value[Symbol.iterator] === "function" ? value : value.transfer;
    const list = sequence === undefined ? [] : [...sequence];
    for (const entry of list) {
      if (entry === null || (typeof entry !== "object" && typeof entry !== "function")) {
        throw new TypeError("transfer must hold objects");
      }
    }
    return list;
  }

  // One task per queued message, each delivering the oldest the port still has: a port
  // that was closed or transferred since has none.
  function schedule(found) {
    found.realm.queueTask(() => {
      if (found.detached) return;
      const record = found.queue.shift();
      if (record === undefined) return;
      if (found.listener === undefined) found.realm.deliver(found.port, record);
      else found.listener(record.value);
    });
  }

  // https://html.spec.whatwg.org/multipage/web-messaging.html#dom-messageport-start
  function enable(found) {
    if (found.enabled) return;
    found.enabled = true;
    for (let count = found.queue.length; count > 0; count -= 1) schedule(found);
  }

  // https://html.spec.whatwg.org/multipage/web-messaging.html#disentangle
  function disentangle(found) {
    if (found.entangled !== null) found.entangled.entangled = null;
    found.entangled = null;
  }

  function entangledPorts() {
    const ports = [new MessagePort(making), new MessagePort(making)];
    const [first, second] = ports.map((port) => states.get(port));
    first.entangled = second;
    second.entangled = first;
    return ports;
  }

  // https://html.spec.whatwg.org/multipage/web-messaging.html#message-port-post-message-steps
  function post(found, message, list) {
    const target = found.entangled;
    if (list.includes(found.port)) throw dataCloneError("A port cannot transfer itself");
    const doomed = target !== null && list.includes(target.port);
    const into = target === null || doomed ? realm : target.realm;
    const record = into.serialize(message, list);
    if (target === null || doomed) return;
    target.queue.push(record);
    if (target.enabled) schedule(target);
  }

  // https://html.spec.whatwg.org/multipage/web-messaging.html#dom-messageport-close
  function close(found) {
    found.detached = true;
    disentangle(found);
  }

  class MessagePort extends bindings.interfaces.EventTarget {
    constructor(token = undefined) {
      if (token !== making) throw new TypeError("Illegal constructor");
      super();
      states.set(this, {
        port: this, realm, entangled: null, queue: [], enabled: false, detached: false, listener: undefined,
      });
    }

    postMessage(message, transferOrOptions = undefined) {
      if (arguments.length === 0) throw new TypeError("postMessage needs a message");
      const list = transferListOf(transferOrOptions);
      post(state(this), message, list);
    }

    start() {
      enable(state(this));
    }

    close() {
      close(state(this));
    }
  }
  for (const type of ["message", "messageerror"]) {
    bindings.defineEventHandler(MessagePort, type, (object) => states.has(object));
  }
  // Setting onmessage starts the port.
  const handler = Object.getOwnPropertyDescriptor(MessagePort.prototype, "onmessage");
  const starting = {
    set onmessage(value) {
      handler.set.call(this, value);
      enable(state(this));
    },
  };
  Object.defineProperty(MessagePort.prototype, "onmessage", {
    ...handler, set: Object.getOwnPropertyDescriptor(starting, "onmessage").set,
  });
  Object.defineProperty(MessagePort.prototype, Symbol.toStringTag, { value: "MessagePort", configurable: true });

  function channelState(channel) {
    const found = channels.get(channel);
    if (found === undefined) throw new TypeError("Illegal invocation");
    return found;
  }

  // https://html.spec.whatwg.org/multipage/web-messaging.html#dom-messagechannel
  class MessageChannel {
    constructor() {
      const [port1, port2] = entangledPorts();
      channels.set(this, { port1, port2 });
    }

    get port1() { return channelState(this).port1; }
    get port2() { return channelState(this).port2; }
  }
  Object.defineProperty(MessageChannel.prototype, Symbol.toStringTag, { value: "MessageChannel", configurable: true });

  // What StructuredClone.js asks when a transfer list holds a port.
  bindings.isMessagePort = (object) => states.has(object);
  bindings.isDetachedMessagePort = (port) => states.get(port).detached;
  bindings.makeMessagePort = () => new MessagePort(making);

  // A port's transfer steps and the new port's transfer-receiving steps in one: `to` takes
  // `from`'s entanglement and queued messages, its queue disabled, and `from` is detached.
  // https://html.spec.whatwg.org/multipage/web-messaging.html#message-ports
  bindings.moveMessagePort = function (from, to) {
    const source = states.get(from);
    const destination = states.get(to);
    destination.entangled = source.entangled;
    if (destination.entangled !== null) destination.entangled.entangled = destination;
    destination.queue = source.queue;
    source.queue = [];
    source.entangled = null;
    source.detached = true;
  };

  // What TransferredStreams.js runs its streams over: a pair of ports no page sees, whose
  // messages go to a listener of its own rather than fire as events.
  bindings.entangledMessagePorts = entangledPorts;
  bindings.postToMessagePort = (port, message) => post(states.get(port), message, []);
  bindings.closeMessagePort = (port) => close(states.get(port));
  bindings.listenToMessagePort = function (port, listener) {
    const found = states.get(port);
    found.listener = listener;
    enable(found);
  };

  bindings.expose("MessageChannel", MessageChannel);
  bindings.expose("MessagePort", MessagePort);
})
