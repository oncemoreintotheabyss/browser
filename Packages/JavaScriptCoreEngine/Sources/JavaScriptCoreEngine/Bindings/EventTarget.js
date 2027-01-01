// EventTarget and dispatch, for nodes, the window, and `new EventTarget()`.
// https://dom.spec.whatwg.org/#interface-eventtarget
// https://dom.spec.whatwg.org/#concept-event-dispatch
(function (native, bindings) {
  "use strict";

  const listenerLists = new WeakMap();
  const listenersOf = (target) => {
    let list = listenerLists.get(target);
    if (list === undefined) {
      list = [];
      listenerLists.set(target, list);
    }
    return list;
  };

  // Whether any event listener is registered on the target, as XMLHttpRequest's upload
  // listener flag asks.
  bindings.hasEventListeners = (target) => listenersOf(target).length > 0;

  // The window's event listeners, in the order they were added.
  bindings.windowListeners = () => [...listenersOf(globalThis)];

  // https://dom.spec.whatwg.org/#event-flatten-more
  function flatten(options) {
    if (typeof options === "boolean" || options === undefined || options === null) {
      return { capture: Boolean(options), once: false, passive: false };
    }
    return { capture: Boolean(options.capture), once: Boolean(options.once), passive: Boolean(options.passive) };
  }

  // https://dom.spec.whatwg.org/#get-the-parent: a node's parent, then the window for a
  // document, except for `load`.
  function parentOf(target, event) {
    if (target === globalThis) return null;
    const isNode = target instanceof bindings.interfaces.Node;
    if (!isNode) return null;
    if (target.nodeType === 9) return event.type === "load" ? null : globalThis;
    return target.parentNode;
  }

  // "Report the exception": an `error` event at the window, or the console when nothing
  // listens, unless the caller reports it there itself (`thrownToHost`). An exception thrown
  // while an error is being reported, by a handler of its event, goes to the console alone.
  // https://html.spec.whatwg.org/multipage/webappapis.html#report-an-exception
  let inErrorReportingMode = false;
  bindings.reportException = function (error, thrownToHost) {
    if (inErrorReportingMode) {
      console.error("Uncaught " + String(error));
      return;
    }
    inErrorReportingMode = true;
    try {
      reportAtWindow(error, thrownToHost);
    } finally {
      inErrorReportingMode = false;
    }
  };

  function reportAtWindow(error, thrownToHost) {
    const event = bindings.trusted(new bindings.interfaces.ErrorEvent("error", { cancelable: true, error,
      message: String(error && error.message !== undefined ? error.message : error) }));
    let handled = false;
    if (typeof globalThis.onerror === "function") {
      try {
        handled = globalThis.onerror.call(globalThis, event.message, "", 0, 0, error) === true;
      } catch (thrown) {
        bindings.reportException(thrown);
      }
    }
    const notCanceled = globalThis.dispatchEvent(event);
    if (!thrownToHost && !handled && notCanceled && listenersOf(globalThis).every((listener) => listener.type !== "error")) {
      console.error("Uncaught " + String(error));
    }
  }

  // https://dom.spec.whatwg.org/#concept-event-listener-inner-invoke, yielding after each
  // listener it calls.
  function* invoke(target, event, phase) {
    const state = bindings.eventState(event);
    state.currentTarget = target;
    const listeners = listenersOf(target).slice();
    for (const listener of listeners) {
      if (listener.removed || listener.type !== state.type) continue;
      if (phase === 1 && !listener.capture) continue;
      if (phase === 3 && listener.capture) continue;
      if (listener.once) removeListener(target, listener);
      state.inPassiveListener = listener.passive;
      // The window's current event is the event while the listener runs. JavaScriptCore does
      // not say which realm a callback is from, so it is this realm's window, which holds
      // most listeners an event of this realm reaches.
      const currentEvent = bindings.currentEvent;
      bindings.currentEvent = event;
      try {
        const callback = listener.callback;
        if (typeof callback === "function") {
          callback.call(target, event);
        } else {
          callback.handleEvent(event);
        }
      } catch (error) {
        bindings.reportException(error);
      } finally {
        bindings.currentEvent = currentEvent;
      }
      state.inPassiveListener = false;
      yield;
      if (state.stopImmediatePropagation) return;
    }
  }

  function removeListener(target, listener) {
    listener.removed = true;
    const list = listenersOf(target);
    const index = list.indexOf(listener);
    if (index !== -1) list.splice(index, 1);
  }

  // Dispatches the event, yielding after each listener it calls, and returns whether it was
  // not canceled. A binding firing an event from a task runs these steps through
  // `bindings.runTaskSteps`, so a microtask checkpoint follows each listener. `targetOverride`,
  // when given, is the event's `target` in place of `target`: the document, for a window's
  // `load` (the legacy target override flag).
  function* dispatchSteps(target, event, targetOverride) {
    const state = bindings.eventState(event);
    if (state.dispatching) throw bindings.makeDOMException("InvalidStateError", "The event is being dispatched");
    state.dispatching = true;
    state.target = targetOverride ?? target;
    // A `click` MouseEvent runs the activation behavior of its target, or of the nearest
    // ancestor that has one when it bubbles, once it was dispatched and not canceled.
    const isActivationEvent = bindings.isActivationEvent?.(event) ?? false;
    let activationTarget = null;
    if (isActivationEvent && bindings.hasActivationBehavior(target)) activationTarget = target;
    const path = [];
    for (let current = target; current !== null; current = parentOf(current, event)) {
      path.push(current);
      if (isActivationEvent && state.bubbles && activationTarget === null && bindings.hasActivationBehavior(current)) {
        activationTarget = current;
      }
    }
    state.path = path;
    const preActivation = activationTarget === null ? null : bindings.legacyPreActivation(activationTarget);
    for (let index = path.length - 1; index > 0 && !state.stopPropagation; index -= 1) {
      state.eventPhase = 1;
      yield* invoke(path[index], event, 1);
    }
    if (!state.stopPropagation) {
      state.eventPhase = 2;
      yield* invoke(target, event, 1);
      if (!state.stopImmediatePropagation) yield* invoke(target, event, 3);
    }
    for (let index = 1; index < path.length && state.bubbles && !state.stopPropagation; index += 1) {
      state.eventPhase = 3;
      yield* invoke(path[index], event, 3);
    }
    state.eventPhase = 0;
    state.currentTarget = null;
    state.dispatching = false;
    state.stopPropagation = false;
    state.stopImmediatePropagation = false;
    if (activationTarget !== null && !state.canceled) {
      bindings.runActivationBehavior(activationTarget, event, preActivation);
    } else if (activationTarget !== null) {
      bindings.legacyCanceledActivation(preActivation);
    }
    return !state.canceled;
  }
  bindings.dispatchSteps = dispatchSteps;

  function dispatch(target, event) {
    const steps = dispatchSteps(target, event);
    let step = steps.next();
    while (!step.done) step = steps.next();
    return step.value;
  }

  class EventTarget {
    addEventListener(type, callback, options) {
      if (callback === null || callback === undefined) return;
      const { capture, once, passive } = flatten(options);
      const list = listenersOf(bindings.windowOf(this ?? globalThis));
      const exists = list.some((listener) =>
        listener.type === String(type) && listener.callback === callback && listener.capture === capture);
      if (!exists) list.push({ type: String(type), callback, capture, once, passive, removed: false });
    }
    removeEventListener(type, callback, options) {
      const { capture } = flatten(options);
      const target = bindings.windowOf(this ?? globalThis);
      const listener = listenersOf(target).find((candidate) =>
        candidate.type === String(type) && candidate.callback === callback && candidate.capture === capture);
      if (listener !== undefined) removeListener(target, listener);
    }
    dispatchEvent(event) {
      if (!bindings.isEvent(event)) throw new TypeError("dispatchEvent needs an Event");
      return dispatch(bindings.windowOf(this ?? globalThis), event);
    }
  }

  // The window is an EventTarget too.
  for (const name of ["addEventListener", "removeEventListener", "dispatchEvent"]) {
    Object.defineProperty(globalThis, name, {
      value: EventTarget.prototype[name], writable: true, configurable: true, enumerable: true
    });
  }

  bindings.expose("EventTarget", EventTarget);
})
