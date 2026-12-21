const source = (chunks) => new ReadableStream({
  start(controller) {
    for (const chunk of chunks) controller.enqueue(chunk);
    controller.close();
  },
});

const readAll = async (stream) => {
  const chunks = [];
  for await (const chunk of stream) chunks.push(chunk);
  return chunks;
};

const decoder = new TextDecoderStream("utf-8", { fatal: true });
console.log(decoder.encoding, decoder.fatal, decoder.ignoreBOM, String(decoder));
readAll(source([new Uint8Array([0x68, 0xC3]), new Uint8Array([0xA9]), new Uint8Array([])]).pipeThrough(decoder))
  .then((chunks) => console.log("decoded", JSON.stringify(chunks)));

readAll(source([new Uint8Array([0xC3])]).pipeThrough(new TextDecoderStream("utf-8", { fatal: true })))
  .catch((error) => console.log("fatal", error.constructor.name));

const encoder = new TextEncoderStream();
console.log(encoder.encoding, String(encoder));
readAll(source(["hé", "\ud83d", "\ude00", "", "\ud83d"]).pipeThrough(encoder))
  .then((chunks) => console.log("encoded", chunks.map((chunk) => Array.from(chunk).join(",")).join(" | ")));
