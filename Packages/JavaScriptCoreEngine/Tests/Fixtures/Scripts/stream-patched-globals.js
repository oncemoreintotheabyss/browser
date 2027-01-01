const report = [];
const IntrinsicPromise = Promise;
const intrinsicThen = Promise.prototype.then;

// What a page's own code may replace, and a stream must not see while it works.
const trapped = ["autoAllocateChunkSize", "cancel", "highWaterMark", "pull", "size", "start", "type", "write"];
let looks = 0;
const patch = () => {
  Promise.prototype.then = () => { throw new Error("the page's then() was called"); };
  Promise.prototype.catch = () => { throw new Error("the page's catch() was called"); };
  globalThis.Promise = function () { throw new Error("the page's Promise was called"); };
  for (const name of trapped) {
    Object.defineProperty(Object.prototype, name, {
      get() { looks += 1; return undefined; },
      configurable: true,
    });
  }
};
const intrinsicCatch = Promise.prototype.catch;
const restore = () => {
  globalThis.Promise = IntrinsicPromise;
  Promise.prototype.then = intrinsicThen;
  Promise.prototype.catch = intrinsicCatch;
  for (const name of trapped) delete Object.prototype[name];
};

const numbers = new ReadableStream({
  start(controller) {
    for (const number of [1, 2, 3]) controller.enqueue(number);
    controller.close();
  },
});
const bytes = new ReadableStream({ type: "bytes" });
// Made before the patches: resolving its start promise with another looks up `then`, as the
// standard has it.
const identity = new TransformStream();

patch();
let branches;
let piped;
try {
  branches = numbers.tee();
  bytes.tee();
  new ReadableStream().pipeTo(new WritableStream());
  piped = branches[0].pipeThrough(identity);
  report.push(`quiet, ${looks} looks`);
} catch (error) {
  report.push(error.message);
} finally {
  restore();
}

(async () => {
  const read = [];
  for await (const number of piped) read.push(number);
  for await (const number of branches[1]) read.push(number);
  report.push(read.join(","));
  console.log(report.join(" | "));
})();
