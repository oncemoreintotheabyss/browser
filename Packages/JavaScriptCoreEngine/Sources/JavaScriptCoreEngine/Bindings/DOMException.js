// DOMException, which native functions throw for a DOMError.
// https://webidl.spec.whatwg.org/#idl-DOMException
(function (native, bindings) {
  "use strict";

  const legacyCodes = {
    IndexSizeError: 1,
    HierarchyRequestError: 3,
    WrongDocumentError: 4,
    InvalidCharacterError: 5,
    NoModificationAllowedError: 7,
    NotFoundError: 8,
    NotSupportedError: 9,
    InUseAttributeError: 10,
    InvalidStateError: 11,
    SyntaxError: 12,
    InvalidModificationError: 13,
    NamespaceError: 14,
    InvalidAccessError: 15,
    TypeMismatchError: 17,
    SecurityError: 18,
    NetworkError: 19,
    AbortError: 20,
    URLMismatchError: 21,
    QuotaExceededError: 22,
    TimeoutError: 23,
    InvalidNodeTypeError: 24,
    DataCloneError: 25
  };

  // Each exception's name and message, which the prototype's getters and a structured clone
  // read, of whatever realm the exception is.
  const states = bindings.sharedWeakMap("domExceptions");

  function state(object) {
    const found = states.get(object);
    if (found === undefined) throw new TypeError("Illegal invocation");
    return found;
  }

  // An Error object, so that it has a stack, whose prototype is new.target's; the interface
  // object itself does not inherit from Error, only its prototype object does.
  // https://webidl.spec.whatwg.org/#es-DOMException-specialness
  class DOMException {
    constructor(message = undefined, name = undefined) {
      const exception = Reflect.construct(Error, [], new.target);
      states.set(exception, {
        message: message === undefined ? "" : `${message}`,
        name: name === undefined ? "Error" : `${name}`,
      });
      return exception;
    }

    get name() { return state(this).name; }
    get message() { return state(this).message; }
    get code() { return legacyCodes[state(this).name] ?? 0; }
  }
  Object.setPrototypeOf(DOMException.prototype, Error.prototype);
  Object.defineProperty(DOMException.prototype, Symbol.toStringTag, {
    value: "DOMException", configurable: true
  });

  // The legacy code constants, in code order: some codes have no error name, and some names
  // are not the error's.
  // https://webidl.spec.whatwg.org/#dfn-error-names-table
  const constants = [
    "INDEX_SIZE_ERR",
    "DOMSTRING_SIZE_ERR",
    "HIERARCHY_REQUEST_ERR",
    "WRONG_DOCUMENT_ERR",
    "INVALID_CHARACTER_ERR",
    "NO_DATA_ALLOWED_ERR",
    "NO_MODIFICATION_ALLOWED_ERR",
    "NOT_FOUND_ERR",
    "NOT_SUPPORTED_ERR",
    "INUSE_ATTRIBUTE_ERR",
    "INVALID_STATE_ERR",
    "SYNTAX_ERR",
    "INVALID_MODIFICATION_ERR",
    "NAMESPACE_ERR",
    "INVALID_ACCESS_ERR",
    "VALIDATION_ERR",
    "TYPE_MISMATCH_ERR",
    "SECURITY_ERR",
    "NETWORK_ERR",
    "ABORT_ERR",
    "URL_MISMATCH_ERR",
    "QUOTA_EXCEEDED_ERR",
    "TIMEOUT_ERR",
    "INVALID_NODE_TYPE_ERR",
    "DATA_CLONE_ERR",
  ];

  for (const [index, constant] of constants.entries()) {
    const code = index + 1;
    Object.defineProperty(DOMException, constant, { value: code, enumerable: true });
    Object.defineProperty(DOMException.prototype, constant, { value: code, enumerable: true });
  }

  // Attributes are enumerable, as Web IDL defines them.
  // https://webidl.spec.whatwg.org/#es-attributes
  for (const attribute of ["name", "message", "code"]) {
    Object.defineProperty(DOMException.prototype, attribute, { enumerable: true });
  }

  // A dictionary member of type `double`: a finite number, or a TypeError.
  // https://webidl.spec.whatwg.org/#js-double
  function toDouble(value, member) {
    const number = Number(value);
    if (!Number.isFinite(number)) throw new TypeError(`${member} is not a finite number`);
    return number;
  }

  // QuotaExceededError, the DOMException that says how much was asked for and how much was
  // allowed.
  // https://webidl.spec.whatwg.org/#quotaexceedederror
  class QuotaExceededError extends DOMException {
    #quota = null;
    #requested = null;

    constructor(message = "", options = undefined) {
      super(message, "QuotaExceededError");
      if (options !== undefined && options !== null && typeof options !== "object" && typeof options !== "function") {
        throw new TypeError("The options are not a dictionary");
      }
      const quota = options?.quota;
      const requested = options?.requested;
      if (quota !== undefined) {
        this.#quota = toDouble(quota, "quota");
        if (this.#quota < 0) throw new RangeError("quota is negative");
      }
      if (requested !== undefined) {
        this.#requested = toDouble(requested, "requested");
        if (this.#requested < 0) throw new RangeError("requested is negative");
      }
      if (this.#quota !== null && this.#requested !== null && this.#requested < this.#quota) {
        throw new RangeError("requested is less than quota");
      }
    }

    get quota() { return this.#quota; }
    get requested() { return this.#requested; }
  }
  for (const attribute of ["quota", "requested"]) {
    Object.defineProperty(QuotaExceededError.prototype, attribute, { enumerable: true });
  }
  Object.defineProperty(QuotaExceededError.prototype, Symbol.toStringTag, {
    value: "QuotaExceededError", configurable: true
  });

  bindings.domExceptionState = (object) => states.get(object);
  bindings.makeDOMException = (name, message) => new DOMException(message, name);
  bindings.makeQuotaExceededError = (message, quota, requested) =>
    new QuotaExceededError(message, { quota, requested });
  Object.defineProperty(globalThis, "DOMException", {
    value: DOMException, writable: true, configurable: true
  });
  Object.defineProperty(globalThis, "QuotaExceededError", {
    value: QuotaExceededError, writable: true, configurable: true
  });
})
