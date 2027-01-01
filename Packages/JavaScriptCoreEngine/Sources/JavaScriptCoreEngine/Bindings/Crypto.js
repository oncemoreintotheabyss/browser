// Crypto and the window's crypto: random values and UUIDs, from the system's generator. There
// is no `subtle`, and `randomUUID()` is in every page, as nothing tells the bindings whether
// the page is a secure context.
// https://w3c.github.io/webcrypto/#crypto-interface
(function (native, bindings) {
  "use strict";

  const making = Symbol("making a Crypto");
  const cryptos = new WeakSet();

  // The views whose elements random bytes can fill: every integer type's. A view says its own
  // type whatever its realm.
  // https://w3c.github.io/webcrypto/#Crypto-method-getRandomValues
  const integerTypes = [
    "BigInt64Array", "BigUint64Array", "Int16Array", "Int32Array", "Int8Array", "Uint16Array",
    "Uint32Array", "Uint8Array", "Uint8ClampedArray"
  ];
  const typeOf = Object.getOwnPropertyDescriptor(
    Object.getPrototypeOf(Uint8Array.prototype), Symbol.toStringTag).get;
  const quota = 65536;

  function checked(object) {
    if (!cryptos.has(object)) throw new TypeError("Illegal invocation");
  }

  const randomBytes = (count) => bindings.fromByteString(native.randomBytes(count));

  class Crypto {
    constructor(token) {
      if (token !== making) bindings.illegalConstructor();
      cryptos.add(this);
    }

    getRandomValues(array) {
      checked(this);
      if (!ArrayBuffer.isView(array) || !bindings.isArrayBuffer(array.buffer)) {
        throw new TypeError("getRandomValues() needs an ArrayBufferView");
      }
      if (!integerTypes.includes(Reflect.apply(typeOf, array, []))) {
        throw bindings.makeDOMException("TypeMismatchError", "The array's elements are not integers");
      }
      const { buffer, byteLength, byteOffset } = array;
      if (byteLength > quota) {
        throw bindings.makeQuotaExceededError(
          `getRandomValues() fills at most ${quota} bytes`, quota, byteLength);
      }
      new Uint8Array(buffer, byteOffset, byteLength).set(randomBytes(byteLength));
      return array;
    }

    // https://w3c.github.io/webcrypto/#Crypto-method-randomUUID
    randomUUID() {
      checked(this);
      const bytes = randomBytes(16);
      bytes[6] = bytes[6] & 0x0F | 0x40;
      bytes[8] = bytes[8] & 0x3F | 0x80;
      const digits = Array.from(bytes, (byte) => byte.toString(16).padStart(2, "0")).join("");
      return [[0, 8], [8, 12], [12, 16], [16, 20], [20, 32]]
        .map(([start, end]) => digits.slice(start, end)).join("-");
    }
  }
  Object.defineProperty(Crypto.prototype, Symbol.toStringTag, { value: "Crypto", configurable: true });
  bindings.expose("Crypto", Crypto);

  // [SameObject] readonly attribute Crypto crypto.
  const crypto = new Crypto(making);
  Object.defineProperty(globalThis, "crypto", {
    get: Object.getOwnPropertyDescriptor({ get crypto() { return crypto; } }, "crypto").get,
    set: undefined,
    enumerable: true,
    configurable: true
  });
})
