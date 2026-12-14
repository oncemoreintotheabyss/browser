const written = [];
const stream = new WritableStream({
  write(chunk) { written.push(chunk); },
  close() { written.push("closed"); },
}, { highWaterMark: 2 });
const writer = stream.getWriter();
console.log(stream.locked, writer.desiredSize, String(stream), String(writer));

(async () => {
  await writer.write("a");
  await writer.write("b");
  await writer.close();
  await writer.closed;
  console.log("written", written.join(","));

  const failing = new WritableStream({ write() { throw new RangeError("full"); } });
  const failingWriter = failing.getWriter();
  const failure = await failingWriter.write("x").catch((error) => error.constructor.name);
  const closedFailure = await failingWriter.closed.catch((error) => error.message);
  let aborted = "";
  const abortable = new WritableStream({ abort(reason) { aborted = reason; } });
  await abortable.abort("stop");
  console.log("errors", failure, closedFailure, aborted);

  const piped = [];
  const source = new ReadableStream({
    start(controller) { controller.enqueue(1); controller.enqueue(2); controller.close(); },
  });
  const pipe = source.pipeTo(new WritableStream({
    write(chunk) { piped.push(chunk); },
    close() { piped.push("end"); },
  }));
  console.log("piping", source.locked);
  await pipe;
  console.log("piped", piped.join(","), source.locked);

  const through = new ReadableStream({ start(controller) { controller.enqueue("t"); controller.close(); } })
    .pipeThrough({ writable: new WritableStream(), readable: new ReadableStream({
      start(controller) { controller.enqueue("r"); controller.close(); },
    }) });
  console.log("through", (await through.getReader().read()).value);

  const erroring = new ReadableStream({ start(controller) { controller.error(new TypeError("source")); } });
  let destinationAborted = "";
  const outcome = await erroring.pipeTo(new WritableStream({ abort(reason) { destinationAborted = reason.message; } }))
    .catch((error) => error.message);
  console.log("pipe error", outcome, destinationAborted);
})();
