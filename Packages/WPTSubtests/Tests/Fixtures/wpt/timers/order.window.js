// Registers a subtest in each timer, so the subtests' order is the timers'.
const named = (name) => () => test(() => {}, name);
setTimeout(named("late"), 100);
setTimeout(named("no delay, set first"));
setTimeout(() => {
  test(() => {}, "sets two more");
  setTimeout(named("set by a timer, sooner than what waits"), 5);
  setTimeout(named("set by a timer, last"), 200);
}, 0);
setTimeout(named("soon, set first"), 10);
setTimeout(named("soon, set second"), 10);
setTimeout(named("before every other"), -1);
setTimeout(named("never due"), Infinity);
