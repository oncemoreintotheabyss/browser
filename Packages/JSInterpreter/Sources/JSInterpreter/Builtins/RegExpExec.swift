import JSHeap
import JSNumerics
import JSRegExp

/// RegExpExec and RegExpBuiltinExec (ECMA-262 sections 22.2.7.1 and
/// 22.2.7.2): running the matcher and building the match array.
extension JSRuntime {
  /// The most backtracking steps one search may take before it throws a
  /// RangeError, so a catastrophic pattern cannot hang the engine.
  static let regExpStepLimit = 50_000_000

  /// RegExpExec ( R, S ): the object's own `exec` if it is callable, which
  /// must return an object or null; else RegExpBuiltinExec.
  ///
  /// ECMA-262 section 22.2.7.1: <https://tc39.es/ecma262/#sec-regexpexec>
  mutating func regExpExec(_ regExp: JSObject, _ string: JSString) throws(JSThrow) -> JSValue {
    let exec = try get(regExp, heap.propertyKey("exec"), receiver: .object(regExp))
    if heap.isCallable(exec) {
      let result = try callFunction(exec, this: .object(regExp), arguments: [.string(string)])
      guard result.isObject || result.isNull else {
        throw makeError(.typeError, "exec must return an object or null")
      }
      return result
    }
    guard isRegExpObject(.object(regExp)) else {
      throw makeError(.typeError, "RegExp exec method called on an incompatible receiver")
    }
    return try regExpBuiltinExec(regExp, string)
  }

  /// RegExpBuiltinExec ( R, S ).
  ///
  /// ECMA-262 section 22.2.7.2: <https://tc39.es/ecma262/#sec-regexpbuiltinexec>
  mutating func regExpBuiltinExec(_ regExp: JSObject, _ string: JSString) throws(JSThrow)
    -> JSValue
  {
    let scope = heap.openRootScope()
    defer { heap.closeRootScope(scope) }
    _ = heap.root(.string(string))
    let lastIndexKey = heap.propertyKey("lastIndex")
    let lastIndex = toLength(try toNumber(get(regExp, lastIndexKey, receiver: .object(regExp))))
    guard let slots = regExpSlots(.object(regExp)), slots.values[1].isString else {
      throw makeError(.typeError, "RegExp exec called on an uninitialized RegExp")
    }
    let matcher = regExpMatcher(slots)
    let flags = matcher.pattern.flags
    let isGlobalOrSticky = flags.contains(.global) || flags.contains(.sticky)
    let input = Array(heap.codeUnits(of: string))
    guard !isGlobalOrSticky || lastIndex <= input.count else {
      try setOrThrow(regExp, lastIndexKey, .number(0))
      return .null
    }
    let match: JSRegExpMatch?
    do {
      match = try matcher.exec(input, lastIndex: lastIndex, stepLimit: Self.regExpStepLimit)
    } catch {
      throw makeError(.rangeError, "Regular expression too complex: it ran past its step limit")
    }
    guard let match else {
      if isGlobalOrSticky { try setOrThrow(regExp, lastIndexKey, .number(0)) }
      return .null
    }
    if isGlobalOrSticky {
      try setOrThrow(regExp, lastIndexKey, .number(Double(match.range.upperBound)))
    }
    noteLegacyMatch(regExp, match, input, string)
    return .object(try matchArray(match, matcher, input, string))
  }

  /// The array RegExpBuiltinExec returns: `index`, `input`, the captures,
  /// `groups`, and with `d` the `indices`.
  private mutating func matchArray(
    _ match: JSRegExpMatch,
    _ matcher: JSRegExpMatcher,
    _ input: [UInt16],
    _ string: JSString
  ) throws(JSThrow) -> JSObject {
    let array = try arrayCreate(match.captures.count)
    _ = heap.root(.object(array))
    try createDataPropertyOrThrow(
      array, heap.propertyKey("index"), .number(Double(match.range.lowerBound)))
    try createDataPropertyOrThrow(array, heap.propertyKey("input"), .string(string))
    for (index, range) in match.captures.enumerated() {
      var value = JSValue.undefined
      if let range { value = stringValue(input[range]) }
      try createDataPropertyOrThrow(array, .index(UInt32(index)), value)
    }
    let groups = try namedGroups(matcher, match) { runtime, range in
      guard let range else { return .undefined }
      return runtime.stringValue(input[range])
    }
    try createDataPropertyOrThrow(array, heap.propertyKey("groups"), groups)
    if matcher.pattern.flags.contains(.hasIndices) {
      let indices = try matchIndices(match, matcher)
      try createDataPropertyOrThrow(array, heap.propertyKey("indices"), .object(indices))
    }
    return array
  }

  /// The `groups` object: one property per group name, in order, or
  /// undefined when the pattern names no group.
  private mutating func namedGroups(
    _ matcher: JSRegExpMatcher,
    _ match: JSRegExpMatch,
    _ value: (inout JSRuntime, Range<Int>?) throws(JSThrow) -> JSValue
  ) throws(JSThrow) -> JSValue {
    let names = matcher.pattern.groupNames.compactMap(\.self)
    guard !names.isEmpty else { return .undefined }
    let groups = heap.makeObject(prototype: nil)
    _ = heap.root(.object(groups))
    var seen: Set<String> = []
    for name in names where seen.insert(name).inserted {
      let range = matcher.range(ofGroupNamed: name, in: match)
      try createDataPropertyOrThrow(groups, heap.propertyKey(name), value(&self, range))
    }
    return .object(groups)
  }

  /// MakeMatchIndicesIndexPairArray: `[start, end]` per capture, and the
  /// same per group name in `groups`.
  ///
  /// ECMA-262 section 22.2.7.8: <https://tc39.es/ecma262/#sec-makematchindicesindexpairarray>
  private mutating func matchIndices(_ match: JSRegExpMatch, _ matcher: JSRegExpMatcher)
    throws(JSThrow) -> JSObject
  {
    func pair(_ runtime: inout JSRuntime, _ range: Range<Int>?) throws(JSThrow) -> JSValue {
      guard let range else { return .undefined }
      return try runtime.arrayFromList([
        .number(Double(range.lowerBound)), .number(Double(range.upperBound)),
      ])
    }
    let indices = try arrayCreate(match.captures.count)
    _ = heap.root(.object(indices))
    for (index, range) in match.captures.enumerated() {
      try createDataPropertyOrThrow(indices, .index(UInt32(index)), pair(&self, range))
    }
    let groups = try namedGroups(matcher, match, pair)
    try createDataPropertyOrThrow(indices, heap.propertyKey("groups"), groups)
    return indices
  }

  /// AdvanceStringIndex ( S, index, unicode ): one code unit, or with
  /// `unicode` one code point.
  ///
  /// ECMA-262 section 22.2.7.3: <https://tc39.es/ecma262/#sec-advancestringindex>
  func advanceStringIndex(_ string: JSString, _ index: Int, unicode: Bool) -> Int {
    guard unicode else { return index + 1 }
    let units = heap.codeUnits(of: string)
    guard index + 1 < units.count else { return index + 1 }
    return index + Self.codePoint(in: units, at: index).count
  }

  /// After an empty match, moves `lastIndex` past it so a global search
  /// makes progress.
  mutating func advanceLastIndexPastEmptyMatch(
    _ regExp: JSObject, _ string: JSString, unicode: Bool
  )
    throws(JSThrow)
  {
    let key = heap.propertyKey("lastIndex")
    let current = toLength(try toNumber(get(regExp, key, receiver: .object(regExp))))
    let next = advanceStringIndex(string, current, unicode: unicode)
    try setOrThrow(regExp, key, .number(Double(next)))
  }
}
