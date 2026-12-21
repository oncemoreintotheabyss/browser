const upper = new TransformStream({
  transform(chunk, controller) {
    controller.enqueue(chunk.toUpperCase());
  },
  flush(controller) {
    controller.enqueue("!");
  },
});
console.log(String(upper), String(upper.readable), String(upper.writable));

const source = new ReadableStream({
  start(controller) {
    controller.enqueue("a");
    controller.enqueue("b");
    controller.close();
  },
});
const pieces = [];
source.pipeThrough(upper).pipeTo(new WritableStream({
  write(chunk) { pieces.push(chunk); },
  close() { console.log("transformed", pieces.join(",")); },
}));

const identity = new TransformStream();
const writer = identity.writable.getWriter();
writer.write("same");
writer.close();
identity.readable.getReader().read().then(({ value }) => console.log("identity", value));

const failing = new TransformStream({
  transform() { throw new Error("bad chunk"); },
});
failing.writable.getWriter().write("x").catch((error) => console.log("write", error.message));
failing.readable.getReader().read().catch((error) => console.log("read", error.message));

try {
  new TransformStream({ readableType: "bytes" });
} catch (error) {
  console.log("type", error.name);
}
