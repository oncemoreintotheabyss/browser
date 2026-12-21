const collect = async (stream) => {
  const chunks = [];
  for await (const chunk of stream) chunks.push(chunk);
  return chunks.join(",");
};

async function* generate() {
  yield "a";
  yield "b";
}

let returned = "not returned";
const endless = {
  [Symbol.iterator]() {
    return {
      next: () => ({ value: "again", done: false }),
      return(value) {
        returned = `returned ${value}`;
        return { done: true };
      },
    };
  },
};

Promise.all([
  collect(ReadableStream.from([1, Promise.resolve(2), 3])),
  collect(ReadableStream.from(generate())),
  collect(ReadableStream.from(ReadableStream.from(new Set(["x", "y"])))),
]).then((results) => console.log(results.join(" ")));

const reader = ReadableStream.from(endless).getReader();
reader.read().then(({ value }) => reader.cancel("why").then(() => console.log(value, returned)));

const failures = [null, "ab", {}, { [Symbol.asyncIterator]: 1 }].map((iterable) => {
  try {
    ReadableStream.from(iterable);
    return "none";
  } catch (error) {
    return error.constructor.name;
  }
});
console.log(failures.join(" "));
