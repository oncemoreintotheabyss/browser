const accessed = [];
const pair = (readable) => ({
  get readable() {
    accessed.push("readable");
    return readable;
  },
  get writable() {
    accessed.push("writable");
    return new WritableStream();
  },
});
const thrown = [undefined, Object.create(ReadableStream.prototype)].map((readable) => {
  try {
    new ReadableStream().pipeThrough(pair(readable));
    return "none";
  } catch (error) {
    return error.constructor.name;
  }
});
const piped = new ReadableStream().pipeThrough(pair(new ReadableStream()));
console.log(thrown.join(" "), accessed.join(","), String(piped));
