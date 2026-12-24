// The options are converted before the input is read, so a `stream` getter that detaches the
// input's buffer leaves nothing to decode.
const decoder = new TextDecoder();
for (const makeInput of [(buffer) => buffer, (buffer) => new Uint8Array(buffer)]) {
  const buffer = new TextEncoder().encode("text").buffer;
  const input = makeInput(buffer);
  const options = { get stream() { buffer.transfer(); return false; } };
  console.log(JSON.stringify(decoder.decode(input, options)));
}
