import JSHeap
import JSNumerics

/// RegExp.prototype [ @@split ] (ECMA-262 section 22.2.6.14).
extension JSRuntime {
  /// RegExp.prototype [ @@split ] ( string, limit ): a sticky copy made with
  /// the species constructor is tried at each position.
  ///
  /// ECMA-262 section 22.2.6.14: <https://tc39.es/ecma262/#sec-regexp.prototype-@@split>
  static func regExpSplit(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow) -> JSValue {
    let scope = runtime.heap.openRootScope()
    defer { runtime.heap.closeRootScope(scope) }
    let (regExp, string) = try runtime.regExpAndString(call, "Symbol.split")
    let constructor = try runtime.speciesConstructor(
      regExp, default: runtime.currentRealm[.regExpConstructor])
    let flags = try runtime.regExpFlagUnits(regExp)
    let unicode = flags.contains(0x75) || flags.contains(0x76)
    let newFlags = flags.contains(0x79) ? flags : flags + [0x79]
    let flagsValue = runtime.stringValue(newFlags)
    _ = runtime.heap.root(flagsValue)
    let splitterValue = try runtime.constructFunction(
      constructor, arguments: [.object(regExp), flagsValue])
    _ = runtime.heap.root(splitterValue)
    guard let splitter = splitterValue.object else {
      throw runtime.makeError(.typeError, "The species constructor did not return an object")
    }
    let array = try runtime.arrayCreate(0)
    _ = runtime.heap.root(.object(array))
    let limitArgument = runtime.argument(call, 1)
    let limit =
      limitArgument.isUndefined
      ? Int(UInt32.max) : Int(toUInt32(try runtime.toNumber(limitArgument)))
    if limit == 0 { return .object(array) }
    var splitting = Splitting(array: array, limit: limit)
    let size = runtime.heap.length(of: string)
    if size == 0 {
      if try runtime.regExpExec(splitter, string).isNull {
        _ = try runtime.appendPiece(.string(string), &splitting)
      }
      return .object(array)
    }
    try runtime.splitPieces(splitter, string, unicode: unicode, &splitting)
    return .object(array)
  }

  /// The array @@split fills, its length so far, and the limit.
  private struct Splitting {
    var array: JSObject
    var limit: Int
    var count = 0
  }

  /// Appends one piece; true when the limit is reached.
  private mutating func appendPiece(_ value: JSValue, _ splitting: inout Splitting) throws(JSThrow)
    -> Bool
  {
    try createDataPropertyOrThrow(splitting.array, indexKey(splitting.count), value)
    splitting.count += 1
    return splitting.count == splitting.limit
  }

  /// The loop of @@split over a non-empty string.
  private mutating func splitPieces(
    _ splitter: JSObject,
    _ string: JSString,
    unicode: Bool,
    _ splitting: inout Splitting
  ) throws(JSThrow) {
    let units = Array(heap.codeUnits(of: string))
    let lastIndexKey = heap.propertyKey("lastIndex")
    var start = 0
    var position = 0
    while position < units.count {
      try countStep()
      try setOrThrow(splitter, lastIndexKey, .number(Double(position)))
      let result = try regExpExec(splitter, string)
      guard let match = result.object else {
        position = advanceStringIndex(string, position, unicode: unicode)
        continue
      }
      _ = heap.root(result)
      let lastIndex = toLength(
        try toNumber(get(splitter, lastIndexKey, receiver: .object(splitter))))
      let end = min(lastIndex, units.count)
      guard end != start else {
        position = advanceStringIndex(string, position, unicode: unicode)
        continue
      }
      if try appendPiece(stringValue(units[start..<position]), &splitting) { return }
      start = end
      let captureCount = max(try lengthOfArrayLike(match) - 1, 0)
      var number = 1
      while number <= captureCount {
        if try appendPiece(element(match, number), &splitting) { return }
        number += 1
      }
      position = start
    }
    _ = try appendPiece(stringValue(units[start...]), &splitting)
  }
}
