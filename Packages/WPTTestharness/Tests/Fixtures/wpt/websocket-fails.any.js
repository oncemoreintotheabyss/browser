promise_test(async () => {
  const socket = new WebSocket("ws://web-platform.test:8666/echo");
  const event = await new Promise(resolve => {
    socket.onopen = resolve;
    socket.onclose = resolve;
  });
  assert_equals(event.type, "close");
}, "The connection fails");
