const frame = document.createElement("iframe");
document.body.appendChild(frame);
const child = frame.contentWindow;
const channel = new MessageChannel();
const seen = [];
channel.port1.onmessage = (event) => seen.push(`parent ${event.data}`);
child.addEventListener("message", (event) => {
  const [port] = event.ports;
  seen.push(`child ${event.data} ${event.ports.length} ${port instanceof child.MessagePort}`);
  port.postMessage("reply");
});
child.postMessage("hello", "*", [channel.port2]);
window.report = () => console.log(seen.join(", "));
