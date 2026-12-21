const enumerable = (object, name) => Object.getOwnPropertyDescriptor(object, name).enumerable;
console.log(
  enumerable(Blob.prototype, "size"),
  enumerable(Blob.prototype, "text"),
  enumerable(ReadableStream, "from"),
  enumerable(XMLHttpRequestEventTarget.prototype, "onload"),
  enumerable(Blob.prototype, "constructor"),
  enumerable(ReadableStream.prototype, Symbol.asyncIterator),
  enumerable(globalThis, "Blob"),
);
