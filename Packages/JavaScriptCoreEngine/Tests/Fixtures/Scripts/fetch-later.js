const thrown = (call) => {
  try {
    call();
    return "none";
  } catch (error) {
    return error.name;
  }
};
console.log(
  thrown(() => fetchLater()),
  thrown(() => fetchLater("ftp://example.org/")),
  thrown(() => fetchLater("data:text/plain,hi")),
  thrown(() => fetchLater("/", { activateAfter: -1 })),
  thrown(() => fetchLater("/", { activateAfter: NaN })),
  thrown(() => fetchLater("/", { method: "POST", body: new ReadableStream(), duplex: "half" }))
);
const controller = new AbortController();
controller.abort();
console.log(thrown(() => fetchLater("/", { signal: controller.signal })));
const result = fetchLater("/later");
console.log(result.activated, Object.prototype.toString.call(result), thrown(() => new FetchLaterResult()));
try {
  (() => { "use strict"; result.activated = true; })();
} catch (error) {
  console.log(error.name, result.activated);
}
