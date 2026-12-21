let controller;
const stream = new ReadableStream({
  type: "bytes",
  start(given) { controller = given; },
});
const reader = stream.getReader({ mode: "byob" });
console.log(String(controller), String(reader));

(async () => {
  const pending = reader.read(new Uint16Array(2));
  const request = controller.byobRequest;
  console.log("request", String(request), request.view.constructor.name, request.view.byteLength);
  request.view.set([1, 0, 2]);
  request.respond(3);
  const first = await pending;
  console.log("respond", first.value.constructor.name, Array.from(first.value), first.done);

  controller.enqueue(new Uint8Array([0, 3, 0]));
  const second = await reader.read(new Uint8Array(4));
  console.log("remainder", Array.from(second.value));

  reader.releaseLock();
  const [left, right] = stream.tee();
  controller.enqueue(new Uint8Array([7, 8]));
  controller.close();
  const fromLeft = await left.getReader().read();
  const fromRight = await right.getReader({ mode: "byob" }).read(new Uint8Array(8));
  console.log("tee", Array.from(fromLeft.value), Array.from(fromRight.value));

  const allocating = new ReadableStream({
    type: "bytes",
    autoAllocateChunkSize: 4,
    pull(given) {
      given.byobRequest.view.set([9]);
      given.byobRequest.respond(1);
    },
  });
  const allocated = await allocating.getReader().read();
  const zero = (() => {
    try {
      new ReadableStream({ type: "bytes", autoAllocateChunkSize: 0 });
      return "none";
    } catch (error) {
      return error.constructor.name;
    }
  })();
  const notBytes = (() => {
    try {
      new ReadableStream().getReader({ mode: "byob" });
      return "none";
    } catch (error) {
      return error.constructor.name;
    }
  })();
  console.log("auto", Array.from(allocated.value), zero, notBytes);
})();
