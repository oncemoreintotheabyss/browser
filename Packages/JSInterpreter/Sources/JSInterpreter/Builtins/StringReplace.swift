import JSHeap
import JSNumerics

/// String.prototype.replace, replaceAll, and split on strings, and
/// GetSubstitution (ECMA-262 sections 22.1.3.19, 22.1.3.20, 22.1.3.23,
/// 22.1.3.19.1).
/// The match GetSubstitution fills a template from: the matched text, the
/// whole string, where the match starts, and its captures (strings or
/// undefined) and named captures (an object or undefined).
struct SubstitutionMatch {
  var matched: [UInt16]
  var string: [UInt16]
  var position: Int
  var captures: [JSValue] = []
  var namedCaptures = JSValue.undefined
}

extension JSRuntime {
  /// String.prototype.replace ( searchValue, replaceValue ).
  static func stringReplace(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    try runtime.replace(call, all: false)
  }

  /// String.prototype.replaceAll ( searchValue, replaceValue ).
  static func stringReplaceAll(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    try runtime.replace(call, all: true)
  }

  private mutating func replace(_ call: HostCall, all: Bool) throws(JSThrow) -> JSValue {
    let method = all ? "String.prototype.replaceAll" : "String.prototype.replace"
    if call.this.isNullish { throw makeError(.typeError, "\(method) called on null or undefined") }
    let searchValue = argument(call, 0)
    var replaceValue = argument(call, 1)
    if searchValue.isObject {
      if all { try requireGlobalFlag(searchValue, method) }
      let replacer = try getMethod(searchValue, .symbol(symbols.replace))
      if !replacer.isUndefined {
        return try callFunction(replacer, this: searchValue, arguments: [call.this, replaceValue])
      }
    }
    let string = try stringUnits(call.this)
    let search = try stringUnits(searchValue)
    let isFunctional = heap.isCallable(replaceValue)
    if !isFunctional { replaceValue = .string(try toString(replaceValue)) }
    let scope = heap.openRootScope()
    defer { heap.closeRootScope(scope) }
    _ = heap.root(replaceValue)
    var positions: [Int] = []
    var next = Self.indexOf(search, in: string, from: 0)
    while let position = next {
      positions.append(position)
      guard all else { break }
      next = Self.indexOf(search, in: string, from: position + max(1, search.count))
    }
    var result: [UInt16] = []
    var end = 0
    for position in positions {
      try countStep()
      let replaced = try replacement(
        replaceValue, isFunctional: isFunctional, matched: search, string: string,
        position: position)
      try checkStringLength(result.count + position - end + replaced.count)
      result += string[end..<position]
      result += replaced
      end = position + search.count
    }
    let rest = string[min(end, string.count)...]
    try checkStringLength(result.count + rest.count)
    return stringValue(result + rest)
  }

  /// The replacement for one match of a string: the function's result, or
  /// the template's substitution.
  private mutating func replacement(
    _ replaceValue: JSValue,
    isFunctional: Bool,
    matched: [UInt16],
    string: [UInt16],
    position: Int
  ) throws(JSThrow) -> [UInt16] {
    guard isFunctional else {
      let match = SubstitutionMatch(matched: matched, string: string, position: position)
      return try getSubstitution(match, template: stringUnits(replaceValue))
    }
    let arguments = [stringValue(matched), .number(Double(position)), stringValue(string)]
    return try stringUnits(callFunction(replaceValue, this: .undefined, arguments: arguments))
  }

  /// GetSubstitution ( matched, str, position, captures, namedCaptures,
  /// replacementTemplate ): the template with `$$`, `$&`, `` $` ``, `$'`,
  /// `$n`, `$nn`, and `$<name>` replaced. A capture is a string or
  /// undefined.
  ///
  /// ECMA-262 section 22.1.3.19.1: <https://tc39.es/ecma262/#sec-getsubstitution>
  mutating func getSubstitution(_ match: SubstitutionMatch, template: [UInt16]) throws(JSThrow)
    -> [UInt16]
  {
    // The pieces first, sharing the captures' storage, so that a result too long to be a
    // string throws before its code units are gathered.
    var pieces: [ArraySlice<UInt16>] = []
    var length = 0
    var literalStart = 0
    var index = 0
    while index < template.count {
      guard template[index] == 0x24, index + 1 < template.count else {
        index += 1
        continue
      }
      let (replacement, consumed) = try substitution(template, at: index, match)
      pieces.append(template[literalStart..<index])
      pieces.append(replacement[...])
      length += index - literalStart + replacement.count
      try checkStringLength(length)
      index += consumed
      literalStart = index
    }
    pieces.append(template[literalStart...])
    try checkStringLength(length + template.count - literalStart)
    return Array(pieces.joined())
  }

  /// One `$` sequence at `index` of the template: what it stands for and
  /// how many code units it takes.
  private mutating func substitution(
    _ template: [UInt16],
    at index: Int,
    _ match: SubstitutionMatch
  ) throws(JSThrow) -> ([UInt16], Int) {
    let string = match.string
    let position = min(match.position, string.count)
    let matchEnd = min(match.position + match.matched.count, string.count)
    switch template[index + 1] {
    case 0x24: return ([0x24], 2)
    case 0x26: return (match.matched, 2)
    case 0x60: return (Array(string[..<position]), 2)
    case 0x27: return (Array(string[matchEnd...]), 2)
    case 0x30...0x39:
      return try captureSubstitution(template, at: index, captures: match.captures)
    case 0x3C:
      return try namedSubstitution(template, at: index, namedCaptures: match.namedCaptures)
    default: return ([0x24], 1)
    }
  }

  /// `$n` or `$nn`: the capture with that number, preferring two digits when
  /// that capture exists; the text itself when neither does.
  private mutating func captureSubstitution(
    _ template: [UInt16],
    at index: Int,
    captures: [JSValue]
  ) throws(JSThrow) -> ([UInt16], Int) {
    func digit(_ offset: Int) -> Int? {
      guard index + offset < template.count, (0x30...0x39).contains(template[index + offset])
      else { return nil }
      return Int(template[index + offset] - 0x30)
    }
    var number = digit(1) ?? 0
    var consumed = 2
    if let second = digit(2), number * 10 + second >= 1, number * 10 + second <= captures.count {
      number = number * 10 + second
      consumed = 3
    }
    guard number >= 1, number <= captures.count else {
      return (Array(template[index..<index + 2]), 2)
    }
    let capture = captures[number - 1]
    return (capture.isUndefined ? [] : try stringUnits(capture), consumed)
  }

  /// `$<name>`: the named capture, when there are named groups.
  private mutating func namedSubstitution(
    _ template: [UInt16],
    at index: Int,
    namedCaptures: JSValue
  ) throws(JSThrow) -> ([UInt16], Int) {
    guard !namedCaptures.isUndefined,
      let close = template[(index + 2)...].firstIndex(of: 0x3E)
    else { return ([0x24, 0x3C], 2) }
    let name = stringValue(template[(index + 2)..<close])
    let capture = try getValue(namedCaptures, try toPropertyKey(name))
    return (capture.isUndefined ? [] : try stringUnits(capture), close - index + 1)
  }
}
