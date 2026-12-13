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

  class DOMException extends Error {
    #name;
    #message;

    constructor(message = "", name = "Error") {
      super(String(message));
      this.#message = String(message);
      this.#name = String(name);
    }

    get name() { return this.#name; }
    get message() { return this.#message; }
    get code() { return legacyCodes[this.#name] ?? 0; }
  }

  for (const [name, code] of Object.entries(legacyCodes)) {
    const constant = name.replace(/([a-z])([A-Z])/g, "$1_$2").toUpperCase().replace(/_ERROR$/, "_ERR");
    Object.defineProperty(DOMException, constant, { value: code, enumerable: true });
    Object.defineProperty(DOMException.prototype, constant, { value: code, enumerable: true });
  }

  bindings.makeDOMException = (name, message) => new DOMException(message, name);
  Object.defineProperty(globalThis, "DOMException", {
    value: DOMException, writable: true, configurable: true
  });
})
