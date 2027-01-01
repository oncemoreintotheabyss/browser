// A source that gives nothing, piped in the task that made it, is asked for one chunk.
let pulls = 0;
new ReadableStream({ pull() { pulls += 1; } }).pipeTo(new WritableStream());
(async () => {
  for (let turn = 0; turn < 10; turn++) await undefined;
  console.log(`${pulls} pull`);
})();
