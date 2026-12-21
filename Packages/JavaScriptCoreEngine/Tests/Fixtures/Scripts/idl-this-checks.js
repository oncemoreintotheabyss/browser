const reason = (promise) => promise.then(() => "fulfilled", (error) => error.constructor.name);
const getter = (prototype, name) => Object.getOwnPropertyDescriptor(prototype, name).get;
Promise.all([
  reason(getter(ReadableStreamDefaultReader.prototype, "closed").call({})),
  reason(getter(ReadableStreamBYOBReader.prototype, "closed").call({})),
  reason(getter(WritableStreamDefaultWriter.prototype, "closed").call({})),
  reason(getter(WritableStreamDefaultWriter.prototype, "ready").call({})),
  reason(fetch.call({}, "https://example.org/")),
  reason(fetch()),
]).then((results) => console.log(results.join(" ")));
try {
  Response.redirect();
} catch (error) {
  console.log(error.constructor.name);
}
