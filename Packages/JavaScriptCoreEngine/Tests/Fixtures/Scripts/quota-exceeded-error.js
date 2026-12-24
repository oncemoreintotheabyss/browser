const thrown = (call) => {
  try {
    call();
    return "none";
  } catch (error) {
    return error.name;
  }
};
const error = new QuotaExceededError("Too big", { quota: 10, requested: 12 });
console.log(error instanceof DOMException, error instanceof QuotaExceededError,
  error.name, error.message, error.code, error.quota, error.requested);
const plain = new QuotaExceededError();
console.log(plain.message === "", plain.quota, plain.requested, Object.getPrototypeOf(QuotaExceededError) === DOMException);
console.log(
  thrown(() => new QuotaExceededError("", { quota: -1 })),
  thrown(() => new QuotaExceededError("", { requested: -1 })),
  thrown(() => new QuotaExceededError("", { quota: 10, requested: 9 })),
  thrown(() => QuotaExceededError("")),
  new DOMException("", "QuotaExceededError").code
);
