const frame = document.createElement("iframe");
document.body.appendChild(frame);
const child = frame.contentWindow;
const seen = [];
let controller;
let childController;
const stream = new ReadableStream({ start(given) { controller = given; } });
new child.ReadableStream({ start(given) { childController = given; } });

const reader = child.ReadableStream.prototype.getReader.call(stream);
seen.push(reader instanceof ReadableStreamDefaultReader);
childController.enqueue.call(controller, "chunk");
const branches = child.ReadableStream.prototype.tee.call(new ReadableStream());
seen.push(branches.every((branch) => branch instanceof ReadableStream));
const bytes = child.ReadableStream.prototype.tee.call(new ReadableStream({ type: "bytes" }));
seen.push(bytes.every((branch) => branch instanceof ReadableStream));
const byteReader = child.ReadableStream.prototype.getReader.call(
  new ReadableStream({ type: "bytes" }), { mode: "byob" });
seen.push(byteReader instanceof ReadableStreamBYOBReader);
const writer = child.WritableStream.prototype.getWriter.call(new WritableStream());
seen.push(writer instanceof WritableStreamDefaultWriter);
const childReader = new child.ReadableStreamDefaultReader(new ReadableStream());
seen.push(childReader instanceof child.ReadableStreamDefaultReader);

(async () => {
  const { value } = await reader.read();
  seen.push(value);
  const waiting = [reader.read(), reader.read()];
  childController.enqueue.call(controller, "later");
  childController.close.call(controller);
  for (const result of await Promise.all(waiting)) seen.push(result instanceof child.Object);
  const written = [];
  const source = new ReadableStream({
    start(given) {
      given.enqueue("piped");
      given.close();
    },
  });
  const upper = new child.TransformStream({
    transform(chunk, given) { given.enqueue(chunk.toUpperCase()); },
  });
  await source.pipeThrough(upper).pipeTo(new WritableStream({ write(chunk) { written.push(chunk); } }));
  seen.push(...written);
  await childReader.cancel();
})().then(() => console.log(seen.join(" ")), (reason) => console.log(`${reason}`, seen.join(" ")));
