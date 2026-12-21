// ByteLengthQueuingStrategy and CountQueuingStrategy: a high-water mark, and the size
// function each one's realm shares.
// https://streams.spec.whatwg.org/#qs-api
(function (native, bindings) {
  "use strict";

  const highWaterMarks = new WeakMap();

  // A QueuingStrategyInit's required highWaterMark, an unrestricted double.
  // https://streams.spec.whatwg.org/#dictdef-queuingstrategyinit
  function highWaterMarkOf(init) {
    if (init !== undefined && init !== null && typeof init !== "object" && typeof init !== "function") {
      throw new TypeError("The strategy's init must be an object");
    }
    const value = init?.highWaterMark;
    if (value === undefined) throw new TypeError("highWaterMark is required");
    return Number(value);
  }

  function highWaterMark(object) {
    if (!highWaterMarks.has(object)) throw new TypeError("Illegal invocation");
    return highWaterMarks.get(object);
  }

  // The realm's size functions: not methods, so they read no `this`.
  // https://streams.spec.whatwg.org/#byte-length-queuing-strategy-size-function
  const byteLengthSize = { size: (chunk) => chunk.byteLength }.size;
  // https://streams.spec.whatwg.org/#count-queuing-strategy-size-function
  const countSize = { size: () => 1 }.size;

  class ByteLengthQueuingStrategy {
    constructor(init) {
      highWaterMarks.set(this, highWaterMarkOf(init));
    }

    get highWaterMark() { return highWaterMark(this); }

    get size() {
      highWaterMark(this);
      return byteLengthSize;
    }
  }

  class CountQueuingStrategy {
    constructor(init) {
      highWaterMarks.set(this, highWaterMarkOf(init));
    }

    get highWaterMark() { return highWaterMark(this); }

    get size() {
      highWaterMark(this);
      return countSize;
    }
  }

  for (const [constructor, tag] of [
    [ByteLengthQueuingStrategy, "ByteLengthQueuingStrategy"],
    [CountQueuingStrategy, "CountQueuingStrategy"],
  ]) {
    Object.defineProperty(constructor.prototype, Symbol.toStringTag, { value: tag, configurable: true });
  }

  bindings.expose("ByteLengthQueuingStrategy", ByteLengthQueuingStrategy);
  bindings.expose("CountQueuingStrategy", CountQueuingStrategy);
})
