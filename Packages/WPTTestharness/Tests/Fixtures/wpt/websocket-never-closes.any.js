promise_test(async () => {
  const socket = new WebSocket("ws://web-platform.test:8666/endless");
  await new Promise(resolve => socket.onclose = resolve);
}, "The connection closes");
