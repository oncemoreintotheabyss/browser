// The page's server opens the connection, and then nothing comes on it.
promise_test(async () => {
  const before = Date.now();
  const socket = new WebSocket("ws://web-platform.test:8666/quiet");
  await new Promise(resolve => socket.onopen = resolve);
  assert_equals(Date.now() - before, 0);
  const order = [];
  setTimeout(() => order.push("due"), 0);
  await new Promise(resolve => setTimeout(resolve, 1000));
  order.push("later");
  await new Promise(resolve => setTimeout(resolve, 1000));
  assert_array_equals(order, ["due", "later"]);
  assert_equals(Date.now() - before, 2000);
  assert_equals(socket.readyState, WebSocket.OPEN);
}, "A later timer fires while a connection is open and quiet");
