const exception = new DOMException("gone", "NotFoundError");
console.log(
  Object.getOwnPropertyNames(exception).filter((key) => ["message", "name"].includes(key)).length,
  Object.getPrototypeOf(DOMException) === Function.prototype,
  Object.getPrototypeOf(DOMException.prototype) === Error.prototype,
  exception instanceof Error,
  Object.prototype.toString.call(exception),
  String(exception),
  exception.code,
);
const getter = Object.getOwnPropertyDescriptor(DOMException.prototype, "message").get;
let thrown = "none";
try {
  getter.call({});
} catch (error) {
  thrown = error.name;
}
console.log(new DOMException().name, new DOMException(null).message, thrown);
