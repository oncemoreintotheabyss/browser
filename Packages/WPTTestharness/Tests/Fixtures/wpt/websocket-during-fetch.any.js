// The page's server answers the fetch only once the page sends "answer".
promise_test(async () => {
  const fetched = fetch("slow");
  const socket = new WebSocket("ws://web-platform.test:8666/echo");
  await new Promise(resolve => socket.onopen = resolve);
  socket.send("answer");
  assert_equals((await fetched).status, 200);
}, "A connection's events run while a fetch waits for its answer");
