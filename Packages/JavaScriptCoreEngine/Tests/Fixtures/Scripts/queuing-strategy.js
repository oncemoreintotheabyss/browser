const bytes = new ByteLengthQueuingStrategy({ highWaterMark: 16 });
const count = new CountQueuingStrategy({ highWaterMark: 2 });
console.log(String(bytes), bytes.highWaterMark, bytes.size(new Uint8Array(5)), bytes.size.name, bytes.size.length);
console.log(String(count), count.highWaterMark, count.size("anything"), count.size === new CountQueuingStrategy({ highWaterMark: 0 }).size);
const failures = [
  () => new CountQueuingStrategy({}),
  () => new ReadableStream({ type: "bytes" }, count),
].map((call) => {
  try {
    call();
    return "none";
  } catch (error) {
    return error.constructor.name;
  }
});
console.log(failures.join(" "));
