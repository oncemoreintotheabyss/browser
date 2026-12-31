// A stand-in for testharness.js and the parts of a window that tests touch while they register
// their subtests. It counts every subtest a file registers; it does not judge any of them.
//
// The Swift side gives it `__wptRead(reference)`, which returns the text of a file in the
// suite resolved against the test, or `undefined`, and `__wptLocation`, the test's URL. It
// reads the outcome with `__wpt.report()`.
(function (global) {
  "use strict";

  const names = [];
  const reasons = [];
  const missingGlobals = [];
  const loadHandlers = [];
  const timers = [];
  let bodyDepth = 0;
  let pendingPromiseTests = 0;
  let promiseTests = Promise.resolve();

  function lowerBound(reason) {
    if (!reasons.includes(reason)) {
      reasons.push(reason);
    }
  }

  // Writes each lone surrogate in a subtest's name as `U+` and its code unit in hex, as
  // testharness.js's `sanitize_unpaired_surrogates` does before it reports, so the names match
  // those a page run reports.
  function sanitizeUnpairedSurrogates(name) {
    return name.replace(
      /([\ud800-\udbff]+)(?![\udc00-\udfff])|(^|[^\ud800-\udbff])([\udc00-\udfff]+)/g,
      (_, leads, prefix, trails) => {
        let output = prefix || "";
        for (const unit of leads || trails) {
          output += "U+" + unit.charCodeAt(0).toString(16);
        }
        return output;
      });
  }

  // Notes a `ReferenceError` so the Swift side can stand in for the global and run again.
  function noteError(error) {
    const prefix = "Can't find variable: ";
    if (error instanceof ReferenceError && error.message.startsWith(prefix)) {
      const name = error.message.slice(prefix.length);
      if (!missingGlobals.includes(name)) {
        missingGlobals.push(name);
      }
    }
  }

  function attempt(body, ...args) {
    bodyDepth += 1;
    try {
      return body(...args);
    } catch (error) {
      noteError(error);
      return undefined;
    } finally {
      bodyDepth -= 1;
    }
  }

  // Anything at all: every property is another one, calling or constructing one gives another
  // one, and it converts to "" or 0. Iterating one, which code that builds subtests from markup
  // does, makes the count a lower bound, since it has no elements.
  const iterationKeys = new Set([
    "entries", "every", "filter", "forEach", "item", "keys", "length", "map", "reduce", "some",
    "values",
  ]);

  // A loop that waits for the stand-in DOM to change, such as one removing children until a
  // given one comes first, never ends. Past this many reads every read throws, which ends it.
  const readBudget = 1_000_000;
  let reads = 0;

  function spendRead() {
    reads += 1;
    if (reads > readBudget) {
      lowerBound("read the stand-ins over a million times, likely in a loop that never ends");
      throw new Error("the stand-ins' read budget is spent");
    }
  }

  function anything(overrides = {}) {
    const children = new Map();
    const target = function () {};
    return new Proxy(target, {
      apply: () => anything(),
      construct: () => anything(),
      defineProperty: () => true,
      deleteProperty(_, key) {
        children.delete(key);
        return true;
      },
      get(_, key) {
        spendRead();
        if (key in overrides) {
          return overrides[key];
        }
        if (key === Symbol.toPrimitive) {
          return (hint) => (hint === "number" ? 0 : "");
        }
        if (typeof key === "symbol" || key === "then" || key === "prototype") {
          if (key === Symbol.iterator) {
            touchedIteration();
            return function* () {};
          }
          return key === "prototype" ? anything() : undefined;
        }
        if (iterationKeys.has(key)) {
          touchedIteration();
        }
        if (key === "length") {
          return 0;
        }
        if (!children.has(key)) {
          children.set(key, anything());
        }
        return children.get(key);
      },
      has: () => true,
      set(_, key, value) {
        children.set(key, value);
        return true;
      },
    });
  }

  function touchedIteration() {
    if (bodyDepth === 0) {
      lowerBound("iterated over the stand-in DOM");
    }
  }

  function addEventListener(type, handler) {
    if (type === "load" || type === "DOMContentLoaded") {
      loadHandlers.push(handler);
    }
  }

  // Puts the timer after every one that runs before it or with it, so `timers` stays in order. A
  // file may leave thousands waiting, too many to sort again for each that runs.
  function setTimeout(handler, delay = 0, ...args) {
    if (typeof handler === "function") {
      const timer = { handler, args, delay: Number(delay) || 0, order: timers.length };
      let start = 0;
      let end = timers.length;
      while (start < end) {
        const middle = (start + end) >> 1;
        if (runsBefore(timer, timers[middle])) {
          end = middle;
        } else {
          start = middle + 1;
        }
      }
      timers.splice(start, 0, timer);
    }
    return timers.length;
  }

  function runsBefore(first, second) {
    return (first.delay - second.delay || first.order - second.order) < 0;
  }

  global.__wptTimers = { setTimeout, addEventListener };
  global.__wptAnything = anything;
  global.__wptAttempt = attempt;
  global.__wptLowerBound = lowerBound;
  global.__wptNoteError = noteError;
  global.__wptNames = names;
  global.__wptPromiseTests = {
    enqueue(body, test) {
      pendingPromiseTests += 1;
      promiseTests = promiseTests
        .then(() => attempt(body, test))
        .catch(noteError)
        .finally(() => {
          pendingPromiseTests -= 1;
        });
    },
  };

  global.__wpt = {
    // Runs the load handlers, after every script has run.
    load() {
      if (typeof global.onload === "function") {
        loadHandlers.unshift(global.onload);
      }
      for (const handler of loadHandlers) {
        attempt(handler, anything());
      }
    },

    // Runs the earliest timer, and says whether there was one.
    runNextTimer() {
      if (timers.length === 0) {
        return false;
      }
      const timer = timers.shift();
      attempt(timer.handler, ...timer.args);
      return true;
    },

    report() {
      if (pendingPromiseTests > 0) {
        lowerBound("a promise test was still waiting");
      }
      // An object, not JSON: subtest names can hold lone surrogates, which JSON cannot carry.
      return { names: names.map(sanitizeUnpairedSurrogates), reasons, missingGlobals };
    },
  };
})(this);
