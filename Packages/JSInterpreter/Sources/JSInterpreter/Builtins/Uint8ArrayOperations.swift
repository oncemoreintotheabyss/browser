import JSHeap

/// The abstract operations Uint8Array's base64 and hex methods share
/// (ECMA-262 section 23.3.3).
extension JSRuntime {
  /// ValidateUint8Array ( ta, accessMode ): a TypeError unless `value` is a
  /// Uint8Array, and one to be written over a mutable buffer.
  ///
  /// ECMA-262 section 23.3.3.4: <https://tc39.es/ecma262/#sec-validateuint8array>
  mutating func validateUint8Array(_ value: JSValue, _ method: String, forWriting: Bool = false)
    throws(JSThrow) -> JSObject
  {
    guard let object = value.object, let view = heap.typedArrayView(of: object),
      view.elementType == .uint8
    else {
      throw makeError(.typeError, "\(method) called on a value that is not a Uint8Array")
    }
    if forWriting { try requireMutable(buffer: view.buffer, method) }
    return object
  }

  /// GetUint8ArrayBytes ( ta ): the bytes the view sees, a TypeError when
  /// it is detached or out of bounds.
  ///
  /// ECMA-262 section 23.3.3.5: <https://tc39.es/ecma262/#sec-getuint8arraybytes>
  mutating func uint8ArrayBytes(_ typedArray: JSObject, _ method: String) throws(JSThrow)
    -> [UInt8]
  {
    let length = try uint8ArrayLength(typedArray, method)
    return (0..<length).map { UInt8(typedArrayElement(typedArray, $0).number ?? 0) }
  }

  /// The length of a Uint8Array that must be in bounds.
  mutating func uint8ArrayLength(_ typedArray: JSObject, _ method: String) throws(JSThrow) -> Int {
    guard let length = heap.typedArrayLength(of: typedArray) else {
      throw makeError(.typeError, "\(method): the Uint8Array is detached or out of bounds")
    }
    return length
  }

  /// SetUint8ArrayBytes ( into, bytes ).
  ///
  /// ECMA-262 section 23.3.3.6: <https://tc39.es/ecma262/#sec-setuint8arraybytes>
  mutating func setUint8ArrayBytes(_ typedArray: JSObject, _ bytes: [UInt8]) {
    for (index, byte) in bytes.enumerated() {
      heap.setTypedArrayElement(typedArray, at: Double(index), Double(byte))
    }
  }

  /// A new Uint8Array of `bytes`.
  mutating func makeUint8Array(_ bytes: [UInt8]) throws(JSThrow) -> JSValue {
    let prototype = currentRealm[.typedArrayPrototypeFor(.uint8)]
    let typedArray = try allocateTypedArray(.uint8, prototype: prototype, length: bytes.count)
    setUint8ArrayBytes(typedArray, bytes)
    return .object(typedArray)
  }

  /// GetOptionsObject ( options ): the options, or nil for undefined.
  ///
  /// ECMA-262 section 14.5.2.1: <https://tc39.es/ecma262/#sec-getoptionsobject>
  mutating func optionsObject(_ options: JSValue, _ method: String) throws(JSThrow) -> JSValue {
    guard options.isUndefined || options.isObject else {
      throw makeError(.typeError, "\(method): the options are not an object")
    }
    return options
  }

  /// An option that must be one of `allowed` strings, not coerced; the
  /// first when it is undefined.
  mutating func stringOption(
    _ options: JSValue,
    _ name: String,
    allowed: [String],
    _ method: String
  ) throws(JSThrow) -> String {
    if options.isUndefined { return allowed[0] }
    let value = try getValue(options, heap.propertyKey(name))
    if value.isUndefined { return allowed[0] }
    guard let string = value.string.map({ heap.repairedSwiftString(of: $0) }),
      allowed.contains(string)
    else {
      throw makeError(
        .typeError, "\(method): \(name) must be one of \(allowed.joined(separator: ", "))")
    }
    return string
  }

  /// The `alphabet` option.
  mutating func base64Alphabet(_ options: JSValue, _ method: String) throws(JSThrow)
    -> Base64Decoder.Alphabet
  {
    let name = try stringOption(options, "alphabet", allowed: ["base64", "base64url"], method)
    return name == "base64" ? .base64 : .base64URL
  }

  /// The `lastChunkHandling` option.
  mutating func lastChunkHandling(_ options: JSValue, _ method: String) throws(JSThrow)
    -> Base64Decoder.LastChunkHandling
  {
    let allowed = ["loose", "strict", "stop-before-partial"]
    switch try stringOption(options, "lastChunkHandling", allowed: allowed, method) {
    case "strict": return .strict
    case "stop-before-partial": return .stopBeforePartial
    default: return .loose
    }
  }

  /// The string argument the decoders take: a TypeError for anything else.
  mutating func encodedString(_ value: JSValue, _ method: String) throws(JSThrow) -> [UInt16] {
    guard let string = value.string else {
      throw makeError(.typeError, "\(method): the argument is not a string")
    }
    return Array(heap.codeUnits(of: string))
  }

  /// Writes what a decoder read into `typedArray`, then throws its
  /// SyntaxError if it had one, else returns `{ read, written }`.
  mutating func finishSetFrom(_ typedArray: JSObject, _ decoded: DecodedBytes, _ method: String)
    throws(JSThrow) -> JSValue
  {
    setUint8ArrayBytes(typedArray, decoded.bytes)
    if decoded.isMalformed { throw makeError(.syntaxError, "\(method): the text is malformed") }
    let result = heap.makeObject(prototype: currentRealm.objectPrototype)
    let scope = heap.openRootScope()
    defer { heap.closeRootScope(scope) }
    _ = heap.root(.object(result))
    try createDataPropertyOrThrow(result, heap.propertyKey("read"), .number(Double(decoded.read)))
    let written = JSValue.number(Double(decoded.bytes.count))
    try createDataPropertyOrThrow(result, heap.propertyKey("written"), written)
    return .object(result)
  }
}
