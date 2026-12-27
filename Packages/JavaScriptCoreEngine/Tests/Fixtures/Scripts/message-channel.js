const channel = new MessageChannel();
const seen = [];
channel.port2.addEventListener("message", (event) => {
  seen.push(`${event.data.text} ${event.origin === ""} ${event.source} ${event.ports.length} ${event.isTrusted} ${event.target === channel.port2}`);
});
channel.port1.postMessage({ text: "first" });
channel.port1.postMessage({ text: "second" });
let thrown = "";
try {
  new MessagePort();
} catch (error) {
  thrown = error.name;
}
console.log(channel.port1 instanceof MessagePort, channel.port1 instanceof EventTarget, channel.port1 === channel.port1, thrown);
window.report = () => console.log(`${seen.length}: ${seen.join(", ")}`);
window.startPort = () => channel.port2.start();
