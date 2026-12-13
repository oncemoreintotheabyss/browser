let pulls = 0;
const stream = new ReadableStream({
  start(controller) { controller.enqueue("a"); },
  pull(controller) {
    pulls += 1;
    if (pulls < 3) controller.enqueue(`p${pulls}`);
    else controller.close();
  },
});
const reader = stream.getReader();
console.log(stream.locked, String(stream), String(reader));

(async () => {
  const seen = [];
  for (;;) {
    const { value, done } = await reader.read();
    if (done) break;
    seen.push(value);
  }
  await reader.closed;
  console.log("read", seen.join(","), stream.locked);
  const whileLocked = (() => {
    try {
      stream.getReader();
      return "none";
    } catch (error) {
      return error.constructor.name;
    }
  })();
  reader.releaseLock();

  const [left, right] = new ReadableStream({
    start(controller) { controller.enqueue(1); controller.enqueue(2); controller.close(); },
  }).tee();
  const fromLeft = [];
  for await (const chunk of left) fromLeft.push(chunk);
  const fromRight = await right.getReader().read();
  console.log("tee", fromLeft.join(","), fromRight.value);

  const failing = new ReadableStream({ start(controller) { controller.error(new RangeError("bad")); } });
  const failure = await failing.getReader().read().catch((error) => error.constructor.name);
  let canceled = "";
  const cancelable = new ReadableStream({ cancel(reason) { canceled = reason; } });
  await cancelable.cancel("stop");
  console.log("errors", failure, canceled, whileLocked, stream.locked);
})();
