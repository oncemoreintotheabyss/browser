// window.postMessage(): a structured clone of the message, delivered as a `message` event at
// the window in a task of its own (one of the page's timers due now), from the entry window
// (`agent.entryWindow`, which stands for the incumbent one) and its origin. A window's origin
// is its document's base URL's: about:blank and srcdoc windows take their creator's. The
// MessagePorts it transfers become the event's `ports`.
// https://html.spec.whatwg.org/multipage/web-messaging.html#dom-window-postmessage
(function (native, bindings) {
  "use strict";

  const origins = bindings.sharedWeakMap("windowOrigins");

  function ownOrigin() {
    if (!native.hasURLParsing()) return "null";
    const parsed = native.parseURL(native.documentBaseURL(), null);
    return parsed.length > 1 && parsed[1] !== "" ? parsed[1] : "null";
  }
  origins.set(globalThis, ownOrigin);

  const originOf = (window) => origins.get(bindings.windowOf(window))?.() ?? "null";

  // The overloads: (message, targetOrigin, transfer) when a third argument is given or the
  // second is not an object, and (message, options) otherwise.
  function targetAndTransfer(argumentCount, second, third) {
    const isOptions = argumentCount < 3 &&
      (second === undefined || second === null || typeof second === "object" || typeof second === "function");
    if (!isOptions) {
      return { targetOrigin: bindings.usvString(second), transfer: third === undefined ? [] : Array.from(third) };
    }
    const options = second ?? {};
    return {
      targetOrigin: options.targetOrigin === undefined ? "/" : bindings.usvString(options.targetOrigin),
      transfer: options.transfer === undefined ? [] : Array.from(options.transfer),
    };
  }

  // https://html.spec.whatwg.org/multipage/web-messaging.html#window-post-message-steps
  function postMessage(message, second = undefined, third = undefined) {
    if (arguments.length === 0) throw new TypeError("postMessage needs a message");
    const { targetOrigin: requested, transfer } = targetAndTransfer(arguments.length, second, third);
    const source = bindings.agent?.entryWindow ?? bindings.window;
    const sourceOrigin = originOf(source);
    let targetOrigin = requested;
    if (targetOrigin === "/") {
      targetOrigin = sourceOrigin;
    } else if (targetOrigin !== "*") {
      const parsed = native.hasURLParsing() ? native.parseURL(targetOrigin, null) : [];
      if (parsed.length === 0) throw bindings.makeDOMException("SyntaxError", `${targetOrigin} is not a valid origin`);
      targetOrigin = parsed[1];
    }
    const { value: data, transferred } = bindings.serializeWithTransfer(message, transfer);
    const ports = transferred.filter((object) => bindings.isMessagePort(object));
    if (!native.hasTimers()) return;
    native.startTimer(0, false, () => {
      if (targetOrigin !== "*" && targetOrigin !== ownOrigin()) return;
      const init = { data, origin: sourceOrigin, source, ports };
      globalThis.dispatchEvent(bindings.trusted(new bindings.interfaces.MessageEvent("message", init)));
    });
  }

  Object.defineProperty(globalThis, "postMessage", {
    value: postMessage, writable: true, enumerable: true, configurable: true
  });
})
