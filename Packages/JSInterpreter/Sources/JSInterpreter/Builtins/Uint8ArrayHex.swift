import JSHeap

/// Uint8Array.fromHex and Uint8Array.prototype's toHex and setFromHex
/// (ECMA-262 section 23.3).
extension JSRuntime {
  /// The base64 and hex functions of Uint8Array and its prototype.
  mutating func installUint8ArrayEncodings(_ context: RealmContext) {
    let constructor = context.realm[.typedArrayConstructorFor(.uint8)]
    let prototype = context.realm[.typedArrayPrototypeFor(.uint8)]
    defineMethod(constructor, "fromBase64", 1, context, Self.uint8ArrayFromBase64)
    defineMethod(constructor, "fromHex", 1, context, Self.uint8ArrayFromHex)
    defineMethod(prototype, "setFromBase64", 1, context, Self.uint8ArraySetFromBase64)
    defineMethod(prototype, "setFromHex", 1, context, Self.uint8ArraySetFromHex)
    defineMethod(prototype, "toBase64", 0, context, Self.uint8ArrayToBase64)
    defineMethod(prototype, "toHex", 0, context, Self.uint8ArrayToHex)
  }

  /// Uint8Array.fromHex ( string ).
  ///
  /// ECMA-262 section 23.3.1.2: <https://tc39.es/ecma262/#sec-uint8array.fromhex>
  static func uint8ArrayFromHex(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    let method = "Uint8Array.fromHex"
    let units = try runtime.encodedString(runtime.argument(call, 0), method)
    let decoded = HexDecoder.decode(units)
    if decoded.isMalformed { throw runtime.makeError(.syntaxError, "\(method): malformed hex") }
    return try runtime.makeUint8Array(decoded.bytes)
  }

  /// Uint8Array.prototype.setFromHex ( string ).
  ///
  /// ECMA-262 section 23.3.2.4: <https://tc39.es/ecma262/#sec-uint8array.prototype.setfromhex>
  static func uint8ArraySetFromHex(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    let method = "Uint8Array.prototype.setFromHex"
    let typedArray = try runtime.validateUint8Array(call.this, method, forWriting: true)
    let units = try runtime.encodedString(runtime.argument(call, 0), method)
    let length = try runtime.uint8ArrayLength(typedArray, method)
    let decoded = HexDecoder.decode(units, maximumLength: length)
    return try runtime.finishSetFrom(typedArray, decoded, method)
  }

  /// Uint8Array.prototype.toHex ( ).
  ///
  /// ECMA-262 section 23.3.2.5: <https://tc39.es/ecma262/#sec-uint8array.prototype.tohex>
  static func uint8ArrayToHex(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    let method = "Uint8Array.prototype.toHex"
    let typedArray = try runtime.validateUint8Array(call.this, method)
    let digits = Array("0123456789abcdef".utf16)
    var result: [UInt16] = []
    for byte in try runtime.uint8ArrayBytes(typedArray, method) {
      result += [digits[Int(byte >> 4)], digits[Int(byte & 0xF)]]
    }
    return runtime.stringValue(result)
  }
}
