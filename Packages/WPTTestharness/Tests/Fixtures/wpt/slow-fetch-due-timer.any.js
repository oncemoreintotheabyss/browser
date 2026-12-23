// The page's fetcher holds each answer for 1.5 s of real time.
promise_test(async () => {
  const order = [];
  const fetched = fetch("slow").then(() => order.push("fetch"));
  await new Promise(resolve => setTimeout(() => {
    order.push("timer");
    resolve();
  }, 0));
  await fetched;
  assert_array_equals(order, ["timer", "fetch"]);
}, "A timer already due fires while a fetch waits for the network");

promise_test(async () => {
  const order = [];
  const timed = new Promise(resolve => setTimeout(() => {
    order.push("timer");
    resolve();
  }, 5));
  await fetch("slow");
  order.push("fetch");
  await timed;
  assert_array_equals(order, ["timer", "fetch"]);
}, "A timer a few milliseconds off fires while a fetch waits for the network");

promise_test(async () => {
  const order = [];
  const timed = new Promise(resolve => setTimeout(() => {
    order.push("timer");
    resolve();
  }, 100));
  await fetch("slow");
  order.push("fetch");
  await timed;
  assert_array_equals(order, ["fetch", "timer"]);
}, "A timer further off does not fire while a fetch waits for the network");
