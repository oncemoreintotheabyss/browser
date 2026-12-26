const log = [];
const socket = new WebSocket("http://echo.example/chat?x", ["chat", "v2"]);
console.log(String(socket), socket.url, socket.readyState, socket.protocol, socket.binaryType, WebSocket.OPEN);

socket.onopen = () => {
  log.push(`open ${socket.readyState} ${socket.protocol}`);
  socket.send("hello");
  socket.binaryType = "arraybuffer";
  socket.send(new Uint8Array([1, 2, 3]));
};
socket.onmessage = (event) => {
  const data = event.data instanceof ArrayBuffer ? new Uint8Array(event.data).join(",") : event.data;
  log.push(`message ${data} ${event.origin}`);
  if (event.data instanceof ArrayBuffer) socket.close(1000, "done");
};
socket.onclose = (event) => {
  log.push(`close ${event.code} ${event.reason} ${event.wasClean} ${socket.readyState} ${event instanceof CloseEvent}`);
  console.log(log.join(" | "));
};
