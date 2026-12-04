@testable import JSRegExp

extension GeneratedRegExpTest {
  /// Runs the test as test262's harness would. Returns why it failed, or nil if it passed.
  func run() -> String? {
    if let syntaxError {
      let pattern = try? JSRegExpPattern(literal: syntaxError)
      return pattern == nil ? nil : "/\(syntaxError.body)/\(syntaxError.flags) parsed"
    }
    var done: Set<Run> = []
    for call in propertyEscapesCalls {
      if let failure = runPropertyEscapes(call, done: &done) { return failure }
    }
    for call in stringsCalls {
      if let failure = runStrings(call) { return failure }
    }
    return nil
  }

  /// A matcher and the symbols it ran on. Aliases of one property parse to the same tree, so a
  /// file's many spellings of one property run once.
  private struct Run: Hashable {
    let pattern: JSRegExpPattern
    let symbols: [UInt32]
  }

  /// `testPropertyEscapes`: the pattern must match all the symbols together, or else each alone.
  private func runPropertyEscapes(_ call: PropertyEscapesCall, done: inout Set<Run>) -> String? {
    guard let pattern = try? JSRegExpPattern(literal: call.literal) else {
      return "/\(call.literal.body)/\(call.literal.flags) did not parse"
    }
    guard done.insert(Run(pattern: pattern, symbols: call.symbols)).inserted else { return nil }
    let matcher = JSRegExpMatcher(pattern: pattern)
    var all: [UInt16] = []
    for symbol in call.symbols { JavaScriptText.appendCodePoint(symbol, to: &all) }
    if matcher.matches(all) { return nil }
    for symbol in call.symbols {
      var units: [UInt16] = []
      JavaScriptText.appendCodePoint(symbol, to: &units)
      if !matcher.matches(units) {
        return "/\(call.literal.body)/\(call.literal.flags) did not match U+\(hex(symbol))"
      }
    }
    return nil
  }

  /// `testPropertyOfStrings`: each match string must match and each non-match string must not,
  /// checked together first as the harness does.
  private func runStrings(_ call: StringsCall) -> String? {
    guard let pattern = try? JSRegExpPattern(literal: call.literal) else {
      return "/\(call.literal.body)/\(call.literal.flags) did not parse"
    }
    let matcher = JSRegExpMatcher(pattern: pattern)
    let name = "/\(call.literal.body)/\(call.literal.flags)"
    if !matcher.matches(Array(call.matchStrings.joined())) {
      if let string = call.matchStrings.first(where: { !matcher.matches($0) }) {
        return "\(name) did not match \(describe(string))"
      }
    }
    if matcher.matches(Array(call.nonMatchStrings.joined())) {
      if let string = call.nonMatchStrings.first(where: { matcher.matches($0) }) {
        return "\(name) matched \(describe(string))"
      }
    }
    return nil
  }

  private func hex(_ value: UInt32) -> String {
    String(value, radix: 16, uppercase: true)
  }

  private func describe(_ string: [UInt16]) -> String {
    string.map { hex(UInt32($0)) }.joined(separator: " ")
  }
}

extension JSRegExpPattern {
  init(literal: GeneratedRegExpTest.Literal) throws {
    try self.init(
      source: literal.body.utf16, flags: JSRegExpFlags(source: literal.flags.utf16))
  }
}

extension JSRegExpMatcher {
  /// `RegExp.prototype.test` on a fresh regular expression.
  func matches(_ input: [UInt16]) -> Bool {
    (try? exec(input, lastIndex: 0)) != nil
  }
}
