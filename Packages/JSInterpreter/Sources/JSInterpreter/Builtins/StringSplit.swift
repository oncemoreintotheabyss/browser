import JSHeap
import JSNumerics

/// String.prototype.split on strings (ECMA-262 section 22.1.3.23).
extension JSRuntime {
  /// String.prototype.split ( separator, limit ).
  ///
  /// ECMA-262 section 22.1.3.23: <https://tc39.es/ecma262/#sec-string.prototype.split>
  static func stringSplit(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow) -> JSValue {
    if call.this.isNullish {
      throw runtime.makeError(.typeError, "String.prototype.split called on null or undefined")
    }
    let separator = runtime.argument(call, 0)
    let limitArgument = runtime.argument(call, 1)
    if !separator.isNullish {
      let splitter = try runtime.getMethod(separator, .symbol(runtime.symbols.split))
      if !splitter.isUndefined {
        return try runtime.callFunction(
          splitter, this: separator, arguments: [call.this, limitArgument])
      }
    }
    let string = try runtime.stringUnits(call.this)
    let limit =
      limitArgument.isUndefined
      ? Int(UInt32.max) : Int(toUInt32(try runtime.toNumber(limitArgument)))
    let separatorUnits = try runtime.stringUnits(separator)
    let pieces = Self.split(
      string, separator: separator.isUndefined ? nil : separatorUnits, limit: limit)
    let values = pieces.map { runtime.stringValue($0) }
    return .object(try runtime.makeArray(values, prototype: runtime.currentRealm.arrayPrototype))
  }

  /// The pieces of `string` between occurrences of `separator`, at most
  /// `limit` of them; the whole string when there is no separator, and
  /// each code unit when it is empty.
  static func split(_ string: [UInt16], separator: [UInt16]?, limit: Int) -> [ArraySlice<UInt16>] {
    if limit == 0 { return [] }
    guard let separator else { return [string[...]] }
    if separator.isEmpty {
      return string.prefix(limit).indices.map { string[$0...$0] }
    }
    if string.isEmpty { return [string[...]] }
    var pieces: [ArraySlice<UInt16>] = []
    var start = 0
    while let found = indexOf(separator, in: string, from: start) {
      pieces.append(string[start..<found])
      if pieces.count == limit { return pieces }
      start = found + separator.count
    }
    pieces.append(string[start...])
    return pieces
  }
}
