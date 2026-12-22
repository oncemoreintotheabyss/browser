// Performance and the window's performance: now() and timeOrigin, read from the wall clock
// to the millisecond, which coarsens them as the standard allows; and the timeline's
// resource timing entries, one per fetch() and sendBeacon() that got a response, with the
// times the page saw (#2166). No other entry types, no observers, no buffer limit.
// https://w3c.github.io/hr-time/#the-performance-interface
// https://w3c.github.io/performance-timeline/#extensions-to-the-performance-interface
(function (native, bindings) {
  "use strict";

  const making = Symbol("making a Performance");
  const performances = new WeakSet();
  const timeOrigin = Date.now();
  const entryStates = new WeakMap();
  // The performance entry buffer, in the order entries were added.
  const timeline = [];

  function checked(object) {
    if (!performances.has(object)) throw new TypeError("Illegal invocation");
    return object;
  }

  function entryState(object) {
    const state = entryStates.get(object);
    if (state === undefined) throw new TypeError("Illegal invocation");
    return state;
  }

  const now = () => Math.max(0, Date.now() - timeOrigin);

  // https://w3c.github.io/performance-timeline/#the-performanceentry-interface
  class PerformanceEntry {
    constructor(token = undefined, state = undefined) {
      if (token !== making) bindings.illegalConstructor();
      entryStates.set(this, state);
    }

    get name() { return entryState(this).name; }
    get entryType() { return entryState(this).entryType; }
    get startTime() { return entryState(this).startTime; }
    get duration() { return entryState(this).duration; }

    toJSON() {
      const state = entryState(this);
      return {
        name: state.name, entryType: state.entryType, startTime: state.startTime, duration: state.duration,
      };
    }
  }
  Object.defineProperty(PerformanceEntry.prototype, Symbol.toStringTag, { value: "PerformanceEntry", configurable: true });
  bindings.expose("PerformanceEntry", PerformanceEntry);

  // The times a page's fetch can give: when it started and when its response came. The
  // network's own times (connection, request, first byte) are not known here, so they are
  // zero, as for a resource without timing allowed.
  // https://w3c.github.io/resource-timing/#sec-performanceresourcetiming
  class PerformanceResourceTiming extends PerformanceEntry {
    constructor(token = undefined, state = undefined) {
      super(token, state);
    }

    get initiatorType() { return entryState(this).initiatorType; }
    get nextHopProtocol() { entryState(this); return ""; }
    get fetchStart() { return entryState(this).startTime; }
    get responseEnd() { const state = entryState(this); return state.startTime + state.duration; }

    toJSON() {
      const state = entryState(this);
      return {
        ...super.toJSON(), initiatorType: state.initiatorType, nextHopProtocol: "",
        fetchStart: state.startTime, responseEnd: state.startTime + state.duration,
      };
    }
  }
  Object.defineProperty(PerformanceResourceTiming.prototype, Symbol.toStringTag, {
    value: "PerformanceResourceTiming", configurable: true,
  });
  bindings.expose("PerformanceResourceTiming", PerformanceResourceTiming);

  // "Mark resource timing" for a fetch of `url` started at `startTime` whose response came now.
  // https://w3c.github.io/resource-timing/#dfn-mark-resource-timing
  bindings.markResourceTiming = function (url, initiatorType, startTime) {
    const state = {
      name: url, entryType: "resource", startTime, duration: Math.max(0, now() - startTime), initiatorType,
    };
    timeline.push(new PerformanceResourceTiming(making, state));
  };
  bindings.performanceNow = now;

  // https://w3c.github.io/performance-timeline/#filter-buffer-map-by-name-and-type
  function filtered(name, type) {
    return timeline.filter((entry) => {
      const state = entryState(entry);
      return (name === undefined || state.name === name) && (type === undefined || state.entryType === type);
    });
  }

  class Performance extends bindings.interfaces.EventTarget {
    constructor(token = undefined) {
      if (token !== making) bindings.illegalConstructor();
      super();
      performances.add(this);
    }

    now() {
      checked(this);
      return now();
    }

    getEntries() {
      checked(this);
      return filtered(undefined, undefined);
    }

    getEntriesByType(type) {
      checked(this);
      if (arguments.length < 1) throw new TypeError("getEntriesByType() needs a type");
      return filtered(undefined, `${type}`);
    }

    getEntriesByName(name, type = undefined) {
      checked(this);
      if (arguments.length < 1) throw new TypeError("getEntriesByName() needs a name");
      return filtered(`${name}`, type === undefined ? undefined : `${type}`);
    }

    get timeOrigin() {
      checked(this);
      return timeOrigin;
    }

    toJSON() {
      checked(this);
      return { timeOrigin };
    }
  }
  Object.defineProperty(Performance.prototype, Symbol.toStringTag, { value: "Performance", configurable: true });
  bindings.expose("Performance", Performance);

  // [Replaceable] readonly attribute Performance performance.
  const performance = new Performance(making);
  Object.defineProperty(globalThis, "performance", {
    get() { return performance; },
    set(value) {
      Object.defineProperty(globalThis, "performance", { value, writable: true, enumerable: true, configurable: true });
    },
    enumerable: true,
    configurable: true
  });
})
