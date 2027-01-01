const seen = [];
const attempt = (call) => {
  try {
    call();
    return "none";
  } catch (error) {
    return error.name;
  }
};
const written = [];
const endings = [];
const readable = new ReadableStream({
  start(controller) {
    controller.enqueue({ text: "chunk" });
    controller.close();
  },
});
const writable = new WritableStream({
  write(chunk) { written.push(chunk); },
  close() { endings.push("closed"); },
});
const transform = new TransformStream({
  transform(chunk, controller) { controller.enqueue(chunk * 2); },
});
const failing = new ReadableStream({
  pull(controller) { controller.enqueue(() => {}); },
  cancel(reason) { endings.push(`cancelled ${reason.name}`); },
});
const channel = new MessageChannel();
channel.port2.onmessage = async ({ data, ports }) => {
  seen.push(ports.length, data.readable instanceof ReadableStream, data.readable !== readable);
  const reader = data.readable.getReader();
  seen.push((await reader.read()).value.text, (await reader.read()).done);
  const writer = data.writable.getWriter();
  await writer.write("written");
  await writer.close();
  const doubling = data.transform.writable.getWriter();
  doubling.write(21);
  seen.push((await data.transform.readable.getReader().read()).value);
  await data.failing.getReader().read().catch((error) => seen.push(error.name));
};
const sent = { readable, writable, transform, failing };
channel.port1.postMessage(sent, Object.values(sent));
const locked = attempt(() => structuredClone(readable, { transfer: [readable] }));
const twice = attempt(() => {
  const stream = new TransformStream();
  structuredClone(null, { transfer: [stream, stream.readable] });
});
const untransferred = attempt(() => structuredClone(new WritableStream()));
console.log(readable.locked, writable.locked, transform.readable.locked, locked, twice, untransferred);
window.report = () => console.log(seen.join(" "), written.join(), endings.join());
