const encoder = new TextEncoder();
const bytes = encoder.encode("hé😀\ud800");
console.log(encoder.encoding, bytes instanceof Uint8Array, bytes.join(","), encoder.encode().length,
  String(encoder));

const destination = new Uint8Array(4);
const result = encoder.encodeInto("aé😀", destination);
console.log(result.read, result.written, destination.join(","));

let error = "none";
try {
  encoder.encodeInto("a", []);
} catch (thrown) {
  error = thrown.constructor.name;
}
console.log(error);

const detached = new Uint8Array(new ArrayBuffer(4));
structuredClone(detached.buffer, { transfer: [detached.buffer] });
const intoDetached = encoder.encodeInto("test", detached);
console.log(intoDetached.read, intoDetached.written);
