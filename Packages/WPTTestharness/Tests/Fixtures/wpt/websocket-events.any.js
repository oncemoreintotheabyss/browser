// The page's server answers only once the run waits for it, and sends "one" and "two" as it
// opens, and "three" for the message it is sent.
promise_test(async () => {
  const order = [];
  const later = new Promise(resolve => setTimeout(() => {
    order.push("timer");
    resolve();
  }, 1000));
  const socket = new WebSocket("ws://web-platform.test:8666/echo");
  socket.onopen = () => {
    order.push("open");
    socket.send("more");
  };
  socket.onmessage = event => {
    order.push(event.data);
    if (event.data === "three") socket.close(1000, "done");
  };
  await new Promise(resolve => socket.onclose = event => {
    order.push(`close ${event.code} ${event.reason} ${event.wasClean}`);
    resolve();
  });
  await later;
  assert_array_equals(order, ["open", "one", "two", "three", "close 1000 done true", "timer"]);
}, "A connection's events run in order, before a later timer");
