// A task's steps, run one host call at a time: JavaScriptCore drains its microtask queue
// when a call from the host returns, so this is how a microtask checkpoint falls between
// them, as HTML's "clean up after running script" does after each event listener a task
// fires. The host (`DOMBindings.callFromHost`) runs a task, then its pending steps.
// https://html.spec.whatwg.org/multipage/webappapis.html#clean-up-after-running-script
(function (native, bindings) {
  "use strict";

  const pending = [];
  let isFromHost = false;

  function fromHost(body) {
    const outer = isFromHost;
    isFromHost = true;
    try {
      return body();
    } finally {
      isFromHost = outer;
    }
  }

  // Runs a callback the host calls: a timer's, a fetch's answer.
  bindings.runFromHost = (callback, values) => fromHost(() => Reflect.apply(callback, undefined, values));

  // Runs the next step of the first pending task, and says whether any step is left.
  bindings.runPendingStep = () => {
    if (pending.length === 0) return false;
    const steps = pending[0];
    try {
      if (fromHost(() => steps.next().done)) pending.shift();
    } catch (error) {
      pending.shift();
      throw error;
    }
    return pending.length > 0;
  };

  // Runs a task's steps, a generator that yields where a microtask checkpoint falls: after
  // the host call that runs the task when the host made one, at once otherwise.
  bindings.runTaskSteps = (steps) => {
    if (isFromHost) {
      pending.push(steps);
      return;
    }
    for (let step = steps.next(); !step.done; step = steps.next());
  };
})
