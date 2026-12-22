// AbortController and AbortSignal, with dependent signals as AbortSignal.any() makes them.
// https://dom.spec.whatwg.org/#aborting-ongoing-activities
(function (native, bindings) {
  "use strict";

  // Shared by every realm, so a signal passes another realm's brand checks: a frame's fetch
  // can follow its parent's signal (#2282).
  const signals = bindings.sharedWeakMap("abortSignals");
  const controllers = bindings.sharedWeakMap("abortControllers");
  const making = Symbol("making an AbortSignal");

  function state(signal) {
    const found = signals.get(signal);
    if (found === undefined) throw new TypeError("Illegal invocation");
    return found;
  }

  function defaultReason(name, message) {
    return bindings.makeDOMException(name, message);
  }

  // https://dom.spec.whatwg.org/#run-the-abort-steps
  function runAbortSteps(signal) {
    const current = state(signal);
    for (const algorithm of current.algorithms) algorithm();
    current.algorithms = [];
    signal.dispatchEvent(bindings.trusted(new bindings.interfaces.Event("abort")));
  }

  // https://dom.spec.whatwg.org/#abortsignal-signal-abort
  function signalAbort(signal, reason) {
    const current = state(signal);
    if (current.aborted) return;
    current.aborted = true;
    current.reason = reason === undefined ? defaultReason("AbortError", "signal is aborted without reason") : reason;
    const dependents = [];
    for (const dependent of current.dependents) {
      const dependentState = state(dependent);
      if (dependentState.aborted) continue;
      dependentState.aborted = true;
      dependentState.reason = current.reason;
      dependents.push(dependent);
    }
    runAbortSteps(signal);
    for (const dependent of dependents) runAbortSteps(dependent);
  }

  function makeSignal() {
    return new AbortSignal(making);
  }

  // https://dom.spec.whatwg.org/#create-a-dependent-abort-signal
  function dependentSignal(sources) {
    const result = makeSignal();
    const resultState = state(result);
    for (const source of sources) {
      const sourceState = state(source);
      if (sourceState.aborted) {
        resultState.aborted = true;
        resultState.reason = sourceState.reason;
        return result;
      }
    }
    resultState.dependent = true;
    for (const source of sources) {
      const sourceState = state(source);
      const roots = sourceState.dependent ? sourceState.sources : [source];
      for (const root of roots) {
        if (resultState.sources.includes(root)) continue;
        resultState.sources.push(root);
        state(root).dependents.push(result);
      }
    }
    return result;
  }

  class AbortSignal extends bindings.interfaces.EventTarget {
    constructor(token = undefined) {
      if (token !== making) throw new TypeError("Illegal constructor");
      super();
      signals.set(this, {
        aborted: false, reason: undefined, algorithms: [], dependent: false, sources: [], dependents: [],
        handler: null, handlerListener: null,
      });
    }

    static abort(reason = undefined) {
      const signal = makeSignal();
      const current = state(signal);
      current.aborted = true;
      current.reason = reason === undefined ? defaultReason("AbortError", "signal is aborted without reason") : reason;
      return signal;
    }

    // https://dom.spec.whatwg.org/#dom-abortsignal-timeout
    static timeout(milliseconds) {
      const number = Number(milliseconds);
      if (!Number.isFinite(number) || Math.trunc(number) < 0 || Math.trunc(number) > Number.MAX_SAFE_INTEGER) {
        throw new TypeError("The timeout must be a non-negative integer");
      }
      if (typeof globalThis.setTimeout !== "function") throw new TypeError("This realm has no timers");
      const signal = makeSignal();
      globalThis.setTimeout(() => {
        signalAbort(signal, defaultReason("TimeoutError", "signal timed out"));
      }, Math.trunc(number));
      return signal;
    }

    static any(signalsToFollow) {
      if (typeof signalsToFollow !== "object" || signalsToFollow === null ||
          typeof signalsToFollow[Symbol.iterator] !== "function") {
        throw new TypeError("AbortSignal.any needs a sequence of signals");
      }
      const sources = Array.from(signalsToFollow, (signal) => {
        if (!signals.has(signal)) throw new TypeError("Not an AbortSignal");
        return signal;
      });
      return dependentSignal(sources);
    }

    get aborted() { return state(this).aborted; }
    get reason() { return state(this).reason; }

    throwIfAborted() {
      const current = state(this);
      if (current.aborted) throw current.reason;
    }

    get onabort() { return state(this).handler; }
    set onabort(value) {
      const current = state(this);
      current.handler = typeof value === "function" || (typeof value === "object" && value !== null) ? value : null;
      if (current.handlerListener === null) {
        current.handlerListener = (event) => {
          if (typeof current.handler === "function") current.handler.call(this, event);
        };
        this.addEventListener("abort", current.handlerListener);
      }
    }
  }
  Object.defineProperty(AbortSignal.prototype, Symbol.toStringTag, { value: "AbortSignal", configurable: true });

  class AbortController {
    constructor() {
      controllers.set(this, makeSignal());
    }

    get signal() {
      const signal = controllers.get(this);
      if (signal === undefined) throw new TypeError("Illegal invocation");
      return signal;
    }

    abort(reason = undefined) {
      signalAbort(this.signal, reason);
    }
  }
  Object.defineProperty(AbortController.prototype, Symbol.toStringTag, {
    value: "AbortController", configurable: true,
  });

  // For Request, whose signal follows the one it is given.
  bindings.isAbortSignal = (object) => signals.has(object);
  bindings.dependentAbortSignal = dependentSignal;
  bindings.addAbortAlgorithm = (signal, algorithm) => state(signal).algorithms.push(algorithm);

  bindings.expose("AbortController", AbortController);
  bindings.expose("AbortSignal", AbortSignal);
})
