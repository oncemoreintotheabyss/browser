/// One of test262's generated regular expression tests (`property-escapes/generated` and
/// `unicodeSets/generated`), read as text. They are all made of a few harness calls from
/// `regExpUtils.js`, which `run()` reimplements over the matcher.
struct GeneratedRegExpTest {
  /// A regular expression literal.
  struct Literal {
    let body: String
    let flags: String
  }

  /// `testPropertyEscapes(regExp, symbols, ...)` with the code points of the named `buildString`.
  struct PropertyEscapesCall {
    let literal: Literal
    let symbols: [UInt32]
  }

  /// `testPropertyOfStrings({ regExp, matchStrings, nonMatchStrings })`, also called
  /// `testExtendedCharacterClass`.
  struct StringsCall {
    let literal: Literal
    let matchStrings: [[UInt16]]
    let nonMatchStrings: [[UInt16]]
  }

  /// A negative syntax test's literal, which must not parse.
  var syntaxError: Literal?
  var propertyEscapesCalls: [PropertyEscapesCall] = []
  var stringsCalls: [StringsCall] = []

  init(source: String) {
    let (frontMatter, body) = Self.split(source)
    if frontMatter.contains("negative:") {
      let line = body.split(separator: "\n").last { $0.hasPrefix("/") }
      syntaxError = line.flatMap(Self.literal)
      return
    }
    let symbolSets = Self.symbolSets(in: body)
    for call in Self.calls(named: "testPropertyEscapes(", in: body, closingWith: ");") {
      guard let literal = Self.literal(in: call) else { continue }
      let name = call.contains("nonMatchSymbols") ? "nonMatchSymbols" : "matchSymbols"
      propertyEscapesCalls.append(
        PropertyEscapesCall(literal: literal, symbols: symbolSets[name] ?? []))
    }
    for callee in ["testPropertyOfStrings({", "testExtendedCharacterClass({"] {
      for call in Self.calls(named: callee, in: body, closingWith: "});") {
        guard let literal = Self.literal(in: call) else { continue }
        stringsCalls.append(
          StringsCall(
            literal: literal, matchStrings: Self.strings(named: "matchStrings:", in: call),
            nonMatchStrings: Self.strings(named: "nonMatchStrings:", in: call)))
      }
    }
  }

  private static func split(_ source: String) -> (frontMatter: Substring, body: Substring) {
    guard let end = source.range(of: "---*/") else { return ("", source[...]) }
    return (source[..<end.lowerBound], source[end.upperBound...])
  }

  private static func literal(in text: Substring) -> Literal? {
    guard let start = text.range(of: "/^") ?? text.range(of: "/") else { return nil }
    return JavaScriptText.regularExpressionLiteral(in: text[start.lowerBound...]).map {
      Literal(body: $0.body, flags: $0.flags)
    }
  }

  /// The text of each call to `callee`, up to its closing.
  private static func calls(
    named callee: String, in body: Substring, closingWith closing: String
  ) -> [Substring] {
    var calls: [Substring] = []
    var rest = body
    while let open = rest.range(of: callee) {
      let after = rest[open.upperBound...]
      let close = after.range(of: closing)?.lowerBound ?? after.endIndex
      calls.append(after[..<close])
      rest = after[close...]
    }
    return calls
  }

  /// The code points of each `const name = buildString({ loneCodePoints, ranges })`.
  private static func symbolSets(in body: Substring) -> [String: [UInt32]] {
    var sets: [String: [UInt32]] = [:]
    for name in ["matchSymbols", "nonMatchSymbols"] {
      guard
        let call = calls(named: "const \(name) = buildString(", in: body, closingWith: "});").first
      else { continue }
      let parts = call.split(separator: "ranges:", maxSplits: 1)
      var symbols = hexNumbers(in: parts.first ?? "")
      let bounds = parts.count > 1 ? hexNumbers(in: parts[1]) : []
      for index in stride(from: 0, to: bounds.count - 1, by: 2) {
        symbols.append(contentsOf: bounds[index]...bounds[index + 1])
      }
      sets[name] = symbols
    }
    return sets
  }

  private static func hexNumbers(in text: Substring) -> [UInt32] {
    text.split(whereSeparator: { !$0.isHexDigit && $0 != "x" }).compactMap { token in
      token.hasPrefix("0x") ? UInt32(token.dropFirst(2), radix: 16) : nil
    }
  }

  /// The strings of the array after `key`.
  private static func strings(named key: String, in call: Substring) -> [[UInt16]] {
    guard let start = call.range(of: key) else { return [] }
    let after = call[start.upperBound...]
    let end = after.range(of: "]")?.lowerBound ?? after.endIndex
    return JavaScriptText.stringLiterals(in: after[..<end])
  }
}
