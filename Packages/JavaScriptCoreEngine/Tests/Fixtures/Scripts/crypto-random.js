const thrown = (call) => {
  try {
    call();
    return "nothing";
  } catch (error) {
    return error.name;
  }
};

console.log(`${crypto}`, crypto === window.crypto, crypto instanceof Crypto);
console.log(thrown(() => new Crypto()), thrown(() => Crypto.prototype.randomUUID.call({})));

const uuids = [crypto.randomUUID(), crypto.randomUUID()];
const version4 = /^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/;
console.log(uuids.every((uuid) => version4.test(uuid)), uuids[0] !== uuids[1]);

// The view's bytes are filled, and no others of its buffer.
const words = new Uint32Array(20);
const view = words.subarray(2, 18);
console.log(crypto.getRandomValues(view) === view, view.some((word) => word > 0xFFFF),
  words[0] + words[1] + words[18] + words[19]);

console.log(
  [Int8Array, Uint8ClampedArray, Int16Array, Uint16Array, Int32Array, BigInt64Array, BigUint64Array]
    .map((type) => thrown(() => crypto.getRandomValues(new type(4)))).join(" "));
console.log(
  thrown(() => crypto.getRandomValues(new Float32Array(1))),
  thrown(() => crypto.getRandomValues(new DataView(new ArrayBuffer(1)))),
  thrown(() => crypto.getRandomValues([1])),
  thrown(() => crypto.getRandomValues()));
console.log(
  thrown(() => crypto.getRandomValues(new Uint8Array(65536))),
  thrown(() => crypto.getRandomValues(new Uint8Array(65537))),
  crypto.getRandomValues(new Uint8Array(0)).length);
