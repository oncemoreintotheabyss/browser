// Says which built-ins this realm has, for BuiltinsCoverageTests.
//
// implementedBuiltins(paths) takes [{ id, root, keys, accessor }] and returns the
// ids of those that exist. root is a global's name, an intrinsic such as
// "%TypedArray%", or the placeholder "NativeError" or "TypedArray", which stand
// for each of their constructors; keys is the property path, a symbol written
// "%Symbol.iterator%"; accessor is "get", "set", or "". A path with no keys is
// its root; one with keys exists if the last key is an own property of what the
// others lead to (with a getter or a setter, for an accessor).

// The intrinsics the titles name, reached from script. Those no script can
// reach are not here, so nothing under them is found.
const intrinsics = {
  "%ArrayIteratorPrototype%": () => Object.getPrototypeOf([][Symbol.iterator]()),
  "%AsyncGeneratorPrototype%": () => Object.getPrototypeOf((async function* () {}).prototype),
  "%AsyncIteratorPrototype%": () =>
    Object.getPrototypeOf(Object.getPrototypeOf((async function* () {}).prototype)),
  "%GeneratorPrototype%": () => Object.getPrototypeOf((function* () {}).prototype),
  "%IntlSegmentIteratorPrototype%": () =>
    Object.getPrototypeOf(new Intl.Segmenter().segment("")[Symbol.iterator]()),
  "%IntlSegmentsPrototype%": () => Object.getPrototypeOf(new Intl.Segmenter().segment("")),
  "%IteratorHelperPrototype%": () =>
    Object.getPrototypeOf(Iterator.prototype.map.call([][Symbol.iterator](), (value) => value)),
  "%MapIteratorPrototype%": () => Object.getPrototypeOf(new Map()[Symbol.iterator]()),
  "%RegExpStringIteratorPrototype%": () => Object.getPrototypeOf(/a/[Symbol.matchAll]("")),
  "%SetIteratorPrototype%": () => Object.getPrototypeOf(new Set()[Symbol.iterator]()),
  "%StringIteratorPrototype%": () => Object.getPrototypeOf(""[Symbol.iterator]()),
  "%ThrowTypeError%": () => Object.getOwnPropertyDescriptor(Function.prototype, "caller").get,
  "%TypedArray%": () => Object.getPrototypeOf(Int8Array),
  "%WrapForValidIteratorPrototype%": () => Object.getPrototypeOf(Iterator.from({ next() {} })),
  AsyncFunction: () => Object.getPrototypeOf(async function () {}).constructor,
  AsyncGeneratorFunction: () => Object.getPrototypeOf(async function* () {}).constructor,
  GeneratorFunction: () => Object.getPrototypeOf(function* () {}).constructor,
};

const placeholders = {
  NativeError: [
    "EvalError", "RangeError", "ReferenceError", "SyntaxError", "TypeError", "URIError",
  ],
  TypedArray: [
    "BigInt64Array", "BigUint64Array", "Float16Array", "Float32Array", "Float64Array",
    "Int16Array", "Int32Array", "Int8Array", "Uint16Array", "Uint32Array", "Uint8Array",
    "Uint8ClampedArray",
  ],
};

function isObject(value) {
  return (typeof value === "object" && value !== null) || typeof value === "function";
}

// The objects a root names: none when it is not there.
function roots(root) {
  if (root in placeholders) {
    const names = placeholders[root];
    return names.every((name) => Object.hasOwn(globalThis, name))
      ? names.map((name) => globalThis[name])
      : [];
  }
  if (root in intrinsics) {
    try {
      const value = intrinsics[root]();
      return isObject(value) ? [value] : [];
    } catch {
      return [];
    }
  }
  return Object.hasOwn(globalThis, root) ? [globalThis[root]] : [];
}

function propertyKey(key) {
  return key.startsWith("%Symbol.") ? Symbol[key.slice("%Symbol.".length, -1)] : key;
}

// Whether the path is there below one of its root's objects. A getter on the way
// that throws means it is not.
function has(object, path) {
  try {
    return hasOwnAtEnd(object, path);
  } catch {
    return false;
  }
}

function hasOwnAtEnd(object, path) {
  let holder = object;
  for (const key of path.keys.slice(0, -1)) {
    holder = holder[propertyKey(key)];
    if (!isObject(holder)) {
      return false;
    }
  }
  const descriptor = Object.getOwnPropertyDescriptor(holder, propertyKey(path.keys.at(-1)));
  if (descriptor === undefined) {
    return false;
  }
  if (path.accessor === "") {
    return true;
  }
  return typeof descriptor[path.accessor] === "function";
}

function implementedBuiltins(paths) {
  return paths
    .filter((path) => {
      const objects = roots(path.root);
      if (objects.length === 0) {
        return false;
      }
      return path.keys.length === 0 || objects.every((object) => has(object, path));
    })
    .map((path) => path.id);
}
