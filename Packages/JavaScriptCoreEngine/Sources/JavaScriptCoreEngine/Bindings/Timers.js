// setTimeout(), setInterval(), their clearing, and queueMicrotask(). The page schedules
// timers; a realm whose page has no timers has no setTimeout() or setInterval().
// https://html.spec.whatwg.org/multipage/timers-and-user-prompts.html#timers
// https://html.spec.whatwg.org/multipage/timers-and-user-prompts.html#microtask-queuing
(function (native, bindings) {
  "use strict";

  const define = (name, value) => {
    Object.defineProperty(globalThis, name, { value, writable: true, configurable: true, enumerable: true });
  };

  // What runs when a timer is due: the function with its arguments, or the string as a
  // classic script in the global scope. An exception is reported, as a task's would be.
  function runner(handler, handlerArguments) {
    return function () {
      try {
        if (typeof handler === "function") {
          handler.apply(globalThis, handlerArguments);
        } else {
          (0, eval)(String(handler));
        }
      } catch (error) {
        bindings.reportException(error);
      }
    };
  }

  // https://webidl.spec.whatwg.org/#abstract-opdef-converttoint for `long`.
  const toLong = (value) => {
    const number = Math.trunc(Number(value));
    return Number.isFinite(number) ? number | 0 : 0;
  };

  if (native.hasTimers()) {
    define("setTimeout", function setTimeout(handler, timeout = 0, ...handlerArguments) {
      return native.startTimer(toLong(timeout), false, runner(handler, handlerArguments));
    });
    // A task the bindings queue themselves, which a page script's own setTimeout cannot
    // change.
    bindings.queueTask = (steps) => native.startTimer(0, false, runner(steps, []));
    define("setInterval", function setInterval(handler, timeout = 0, ...handlerArguments) {
      return native.startTimer(toLong(timeout), true, runner(handler, handlerArguments));
    });
    define("clearTimeout", function clearTimeout(id = 0) { native.clearTimer(toLong(id)); });
    define("clearInterval", function clearInterval(id = 0) { native.clearTimer(toLong(id)); });
  }

  define("queueMicrotask", function queueMicrotask(callback) {
    if (typeof callback !== "function") throw new TypeError("queueMicrotask needs a function");
    Promise.resolve().then(() => {
      try {
        callback();
      } catch (error) {
        bindings.reportException(error);
      }
    });
  });
})
