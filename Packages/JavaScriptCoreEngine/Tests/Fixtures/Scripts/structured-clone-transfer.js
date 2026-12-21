const view = new Uint8Array([1, 2, 3, 4]).subarray(1, 3);
const buffer = view.buffer;
const moved = structuredClone(view, { transfer: [buffer] });
console.log(Array.from(moved), moved.byteOffset, moved.buffer.byteLength, buffer.detached, view.length);

const failures = [
  [new ArrayBuffer(1)],
  ["not an object"],
  [{}],
  [buffer],
].map((transfer) => {
  const value = transfer[0] instanceof ArrayBuffer ? null : transfer[0];
  try {
    if (transfer.length === 1 && transfer[0] instanceof ArrayBuffer && !transfer[0].detached) {
      structuredClone(null, { transfer: [transfer[0], transfer[0]] });
    } else {
      structuredClone(value, { transfer });
    }
    return "none";
  } catch (thrown) {
    return thrown.name;
  }
});
console.log(failures.join(" "));
