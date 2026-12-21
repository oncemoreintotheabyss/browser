const readAll = async (stream) => {
  const chunks = [];
  for await (const chunk of stream) chunks.push(chunk);
  return chunks;
};

const response = new Response(new Uint8Array([0x68, 0xC3, 0xA9]), {
  headers: { "Content-Type": "text/plain; charset=utf-16le" },
});
const stream = response.textStream();
console.log(stream instanceof ReadableStream, response.bodyUsed);
readAll(stream).then((chunks) => console.log("text", chunks.join("")));

const empty = new Response();
const first = empty.textStream();
console.log(first !== empty.textStream(), empty.bodyUsed);
readAll(first).then((chunks) => console.log("empty", chunks.length));

const used = new Response("used");
used.text();
try {
  used.textStream();
} catch (error) {
  console.log(error.constructor.name);
}
