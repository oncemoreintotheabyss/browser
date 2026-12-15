const constants = Object.keys(DOMException).filter((key) => key.endsWith("_ERR"));
console.log(constants.length, constants.map((key) => DOMException[key]).join(","));
console.log(DOMException.DOMSTRING_SIZE_ERR, DOMException.INUSE_ATTRIBUTE_ERR,
  DOMException.VALIDATION_ERR, DOMException.URL_MISMATCH_ERR, new DOMException("", "InUseAttributeError").code);
