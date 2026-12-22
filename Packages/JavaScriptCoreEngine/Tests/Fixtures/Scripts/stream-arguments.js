const thrown = (make) => {
  try {
    make();
    return "nothing";
  } catch (error) {
    return error.name ?? error;
  }
};
const strategyFirst = { highWaterMark: 0, get size() { throw "strategy"; } };

console.log("null source", thrown(() => new ReadableStream(null)));
console.log("readable order", thrown(() => new ReadableStream({ get start() { throw "source"; } }, strategyFirst)));
console.log("writable order", thrown(() => new WritableStream({ get start() { throw "sink"; } }, strategyFirst)));
console.log("size first", thrown(() => new WritableStream({}, { size: "not a function", highWaterMark: -1 })));

const sinkMethod = (chunk) => { console.log("written", chunk); };
sinkMethod.call = () => { throw "call"; };
sinkMethod.apply = () => { throw "apply"; };
const writer = new WritableStream({ write: sinkMethod }).getWriter();
writer.write("a");
