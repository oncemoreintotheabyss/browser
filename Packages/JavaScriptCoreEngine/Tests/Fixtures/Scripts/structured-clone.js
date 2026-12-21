const original = { number: 1, text: "a", list: [1, , 3], nested: { flag: true } };
original.self = original;
const copy = structuredClone(original);
console.log(copy !== original, copy.self === copy, copy.nested !== original.nested,
  JSON.stringify(copy.list), 1 in copy.list, copy.nested.flag);

const date = new Date(86400000);
const pattern = /a+b/giu;
const map = new Map([[1, { a: 1 }]]);
const set = new Set(["x", "y"]);
const clones = structuredClone([date, pattern, map, set, new Number(2), new String("s")]);
console.log(clones[0] instanceof Date, clones[0].getTime(), clones[1].source, clones[1].flags,
  clones[2].get(1).a, [...clones[3]].join(), clones[4] instanceof Number, `${clones[5]}`);

const buffer = new Uint8Array([1, 2, 3, 4]).buffer;
const [bufferCopy, view, dataView] = structuredClone(
  [buffer, new Uint8Array(buffer, 1, 2), new DataView(buffer, 2)]);
console.log(bufferCopy !== buffer, bufferCopy.byteLength, view.buffer === bufferCopy,
  view.join(), dataView.getUint8(0), dataView.buffer === bufferCopy);

const error = structuredClone(new RangeError("out"));
const custom = structuredClone(Object.assign(new Error("odd"), { name: "MyError" }));
console.log(error instanceof RangeError, error.message, custom.constructor.name, custom.message);

const exception = structuredClone(new DOMException("gone", "AbortError"));
const file = structuredClone(new File(["hi"], "a.txt", { type: "text/plain", lastModified: 5 }));
console.log(exception instanceof DOMException, exception.name, exception.message,
  file instanceof File, file.name, file.type, file.lastModified, file.size);

for (const value of [() => 1, Symbol("s"), document.body, new WeakMap(), { f() {} }]) {
  try {
    structuredClone(value);
    console.log("cloned");
  } catch (thrown) {
    console.log(thrown instanceof DOMException, thrown.name, thrown.code);
  }
}
