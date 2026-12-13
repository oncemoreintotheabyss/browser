const response = new Response("abc");
const body = response.body;
console.log(body instanceof ReadableStream, response.body === body, response.bodyUsed, new Response().body);

const source = new ReadableStream({
  start(controller) {
    controller.enqueue(new Uint8Array([104, 105]));
    controller.close();
  },
});
const fromStream = new Request("a", { method: "POST", body: source, duplex: "half" });
const errors = [];
for (const attempt of [
  () => new Request("a", { method: "POST", body: new ReadableStream() }),
  () => new Request("a", { method: "POST", body: new ReadableStream(), duplex: "half", keepalive: true }),
  () => new Request("a", { method: "POST", body: new ReadableStream(), duplex: "half", mode: "no-cors" }),
]) {
  try {
    attempt();
    errors.push("none");
  } catch (error) {
    errors.push(error.constructor.name);
  }
}
console.log(fromStream.body === source, fromStream.headers.get("content-type"), errors.join(" "));

(async () => {
  const reader = body.getReader();
  const first = await reader.read();
  console.log("read", first.value instanceof Uint8Array, first.value.length, response.bodyUsed,
    await response.text().catch((error) => error.constructor.name));

  const clone = fromStream.clone();
  console.log("texts", await fromStream.text(), await clone.text(), fromStream.bodyUsed);

  const derived = new Request(new Request("a", { method: "POST", body: "x" }));
  const original = new Request("a", { method: "POST", body: "y" });
  const taken = new Request(original);
  console.log("taken", original.bodyUsed, await taken.text(), await derived.text());

  const chunk = new Uint16Array([1, 2]);
  const teed = new Response(new ReadableStream({ start(controller) { controller.enqueue(chunk); controller.close(); } }));
  const teedClone = teed.clone();
  const [mine, theirs] = [await teed.body.getReader().read(), await teedClone.body.getReader().read()];
  console.log("clone", mine.value === chunk, theirs.value !== chunk, theirs.value instanceof Uint16Array,
    theirs.value.join(","));

  const guarded = new Response(new ReadableStream({
    start(controller) { controller.enqueue(new Uint8Array([111, 107])); controller.close(); },
  }));
  Object.prototype.then = (onFulfilled) => {
    delete Object.prototype.then;
    onFulfilled({ done: false, value: new Uint8Array([33]) });
  };
  const guardedText = await guarded.text();
  delete Object.prototype.then;
  console.log("guarded", guardedText);

  const bad = new Response(new ReadableStream({ start(controller) { controller.enqueue("not bytes"); } }));
  console.log("bad", await bad.text().catch((error) => error.constructor.name));
})();
