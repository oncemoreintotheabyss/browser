const outer = new MessageChannel();
const inner = new MessageChannel();
const seen = [];
const buffer = new Uint8Array([1, 2, 3]).buffer;
outer.port2.onmessage = (event) => {
  const [port] = event.ports;
  seen.push(`${new Uint8Array(event.data.buffer)} ${event.data.port === port} ${port instanceof MessagePort}`);
  port.postMessage("through");
};
inner.port2.onmessage = (event) => seen.push(`inner ${event.data}`);
outer.port1.postMessage({ buffer, port: inner.port1 }, [buffer, inner.port1]);
const failures = [
  () => outer.port1.postMessage(null, [outer.port1]),
  () => outer.port1.postMessage(null, { transfer: [inner.port1] }),
  () => structuredClone(inner.port2),
].map((call) => {
  try {
    call();
    return "none";
  } catch (error) {
    return error.name;
  }
});
console.log(buffer.detached, failures.join(" "));
window.report = () => console.log(seen.join(", "));
