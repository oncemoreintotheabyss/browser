import JSHeap
import JSNumerics

/// RegExp.prototype [ @@replace ] (ECMA-262 section 22.2.6.11).
extension JSRuntime {
  /// RegExp.prototype [ @@replace ] ( string, replaceValue ).
  ///
  /// ECMA-262 section 22.2.6.11: <https://tc39.es/ecma262/#sec-regexp.prototype-@@replace>
  static func regExpReplace(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    let scope = runtime.heap.openRootScope()
    defer { runtime.heap.closeRootScope(scope) }
    let (regExp, string) = try runtime.regExpAndString(call, "Symbol.replace")
    var replaceValue = runtime.argument(call, 1)
    let isFunctional = runtime.heap.isCallable(replaceValue)
    if !isFunctional { replaceValue = .string(try runtime.toString(replaceValue)) }
    _ = runtime.heap.root(replaceValue)
    let results = try runtime.collectMatches(regExp, string)
    let input = Array(runtime.heap.codeUnits(of: string))
    var accumulated: [UInt16] = []
    var nextSourcePosition = 0
    for result in results {
      let match = try runtime.substitutionMatch(result, input)
      let replacement: [UInt16]
      if isFunctional {
        replacement = try runtime.functionalReplacement(replaceValue, match, string)
      } else {
        var match = match
        if !match.namedCaptures.isUndefined {
          match.namedCaptures = .object(try runtime.toObject(match.namedCaptures))
          _ = runtime.heap.root(match.namedCaptures)
        }
        replacement = try runtime.getSubstitution(
          match, template: runtime.stringUnits(replaceValue))
      }
      if match.position >= nextSourcePosition {
        try runtime.checkStringLength(
          accumulated.count + match.position - nextSourcePosition + replacement.count)
        accumulated += input[nextSourcePosition..<match.position] + replacement
        nextSourcePosition = match.position + match.matched.count
      }
    }
    guard nextSourcePosition < input.count else { return runtime.stringValue(accumulated) }
    try runtime.checkStringLength(accumulated.count + input.count - nextSourcePosition)
    return runtime.stringValue(accumulated + input[nextSourcePosition...])
  }

  /// Every result @@replace replaces: the first, or with `g` all of them,
  /// each rooted for the caller's scope.
  private mutating func collectMatches(_ regExp: JSObject, _ string: JSString) throws(JSThrow)
    -> [JSObject]
  {
    let flags = try regExpFlagUnits(regExp)
    let isGlobal = flags.contains(0x67)
    if isGlobal { try setOrThrow(regExp, heap.propertyKey("lastIndex"), .number(0)) }
    var results: [JSObject] = []
    while true {
      try countStep()
      let result = try regExpExec(regExp, string)
      guard let object = result.object else { break }
      _ = heap.root(result)
      results.append(object)
      guard isGlobal else { break }
      let matched = try toString(get(object, .index(0), receiver: result))
      if heap.length(of: matched) == 0 {
        let unicode = flags.contains(0x75) || flags.contains(0x76)
        try advanceLastIndexPastEmptyMatch(regExp, string, unicode: unicode)
      }
    }
    return results
  }

  /// What a match result object says, read the way @@replace reads it.
  private mutating func substitutionMatch(_ result: JSObject, _ input: [UInt16]) throws(JSThrow)
    -> SubstitutionMatch
  {
    let captureCount = max(try lengthOfArrayLike(result) - 1, 0)
    let matched = try stringUnits(get(result, .index(0), receiver: .object(result)))
    let index = try toNumber(get(result, heap.propertyKey("index"), receiver: .object(result)))
    let position = Int(min(max(toIntegerOrInfinity(index), 0), Double(input.count)))
    var captures: [JSValue] = []
    for number in stride(from: 1, through: captureCount, by: 1) {
      try countStep()
      var capture = try element(result, number)
      if !capture.isUndefined { capture = .string(try toString(capture)) }
      _ = heap.root(capture)
      captures.append(capture)
    }
    let groups = try get(result, heap.propertyKey("groups"), receiver: .object(result))
    _ = heap.root(groups)
    return SubstitutionMatch(
      matched: matched, string: input, position: position, captures: captures,
      namedCaptures: groups)
  }

  /// The replacement a function gives: called with the match, the
  /// captures, the position, the string, and the groups if any.
  private mutating func functionalReplacement(
    _ function: JSValue,
    _ match: SubstitutionMatch,
    _ string: JSString
  ) throws(JSThrow) -> [UInt16] {
    var arguments = [stringValue(match.matched)] + match.captures
    arguments += [.number(Double(match.position)), .string(string)]
    if !match.namedCaptures.isUndefined { arguments.append(match.namedCaptures) }
    return try stringUnits(callFunction(function, this: .undefined, arguments: arguments))
  }
}
