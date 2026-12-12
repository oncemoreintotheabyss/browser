import JSHeap

/// Uint8Array.fromBase64 and Uint8Array.prototype's toBase64 and
/// setFromBase64 (ECMA-262 section 23.3).
extension JSRuntime {
  /// Uint8Array.fromBase64 ( string [ , options ] ).
  ///
  /// ECMA-262 section 23.3.1.1: <https://tc39.es/ecma262/#sec-uint8array.frombase64>
  static func uint8ArrayFromBase64(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    let method = "Uint8Array.fromBase64"
    let units = try runtime.encodedString(runtime.argument(call, 0), method)
    let options = try runtime.optionsObject(runtime.argument(call, 1), method)
    var decoder = Base64Decoder(
      units, alphabet: try runtime.base64Alphabet(options, method),
      lastChunkHandling: try runtime.lastChunkHandling(options, method))
    let decoded = decoder.decode()
    if decoded.isMalformed { throw runtime.makeError(.syntaxError, "\(method): malformed base64") }
    return try runtime.makeUint8Array(decoded.bytes)
  }

  /// Uint8Array.prototype.setFromBase64 ( string [ , options ] ).
  ///
  /// ECMA-262 section 23.3.2.2: <https://tc39.es/ecma262/#sec-uint8array.prototype.setfrombase64>
  static func uint8ArraySetFromBase64(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    let method = "Uint8Array.prototype.setFromBase64"
    let typedArray = try runtime.validateUint8Array(call.this, method, forWriting: true)
    let units = try runtime.encodedString(runtime.argument(call, 0), method)
    let options = try runtime.optionsObject(runtime.argument(call, 1), method)
    let alphabet = try runtime.base64Alphabet(options, method)
    let lastChunkHandling = try runtime.lastChunkHandling(options, method)
    let length = try runtime.uint8ArrayLength(typedArray, method)
    var decoder = Base64Decoder(
      units, alphabet: alphabet, lastChunkHandling: lastChunkHandling, maximumLength: length)
    return try runtime.finishSetFrom(typedArray, decoder.decode(), method)
  }

  /// Uint8Array.prototype.toBase64 ( [ options ] ).
  ///
  /// ECMA-262 section 23.3.2.3: <https://tc39.es/ecma262/#sec-uint8array.prototype.tobase64>
  static func uint8ArrayToBase64(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    let method = "Uint8Array.prototype.toBase64"
    let typedArray = try runtime.validateUint8Array(call.this, method)
    let options = try runtime.optionsObject(runtime.argument(call, 0), method)
    let alphabet = try runtime.base64Alphabet(options, method)
    let omitPadding =
      options.isUndefined
      ? false
      : runtime.toBoolean(try runtime.getValue(options, runtime.heap.propertyKey("omitPadding")))
    let bytes = try runtime.uint8ArrayBytes(typedArray, method)
    return runtime.stringValue(encodeBase64(bytes, alphabet: alphabet, omitPadding: omitPadding))
  }

  /// The base64 text of `bytes`.
  static func encodeBase64(
    _ bytes: [UInt8],
    alphabet: Base64Decoder.Alphabet,
    omitPadding: Bool
  ) -> [UInt16] {
    let last: String = alphabet == .base64 ? "+/" : "-_"
    let digits = Array(
      ("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789" + last).utf16)
    var result: [UInt16] = []
    for start in stride(from: 0, to: bytes.count, by: 3) {
      let group = bytes[start..<min(start + 3, bytes.count)]
      let bits = group.reduce(UInt32(0)) { $0 << 8 | UInt32($1) } << (8 * UInt32(3 - group.count))
      let count = group.count + 1
      for position in 0..<count {
        result.append(digits[Int(bits >> UInt32(18 - 6 * position) & 0x3F)])
      }
      if !omitPadding { result += Array(repeating: 0x3D, count: 4 - count) }
    }
    return result
  }
}
