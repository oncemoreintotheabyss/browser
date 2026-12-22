import JSHeap

/// Annex B's String.prototype.substr (ECMA-262 section B.2.2.1).
extension JSRuntime {
  /// String.prototype.substr ( start, length ): up to `length` code units from
  /// `start`, which counts from the end when negative.
  ///
  /// ECMA-262 section B.2.2.1: <https://tc39.es/ecma262/#sec-string.prototype.substr>
  static func stringSubstr(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow) -> JSValue
  {
    let units = try runtime.thisStringUnits(call, "String.prototype.substr")
    let size = Double(units.count)
    let relativeStart = try runtime.integerArgument(call, 0)
    let start =
      relativeStart < 0 ? max(size + relativeStart, 0) : min(relativeStart, size)
    let lengthArgument = runtime.argument(call, 1)
    let length =
      lengthArgument.isUndefined ? size : min(max(try runtime.integerArgument(call, 1), 0), size)
    let end = min(start + length, size)
    guard start < end else { return runtime.stringValue([]) }
    return runtime.stringValue(units[Int(start)..<Int(end)])
  }
}
