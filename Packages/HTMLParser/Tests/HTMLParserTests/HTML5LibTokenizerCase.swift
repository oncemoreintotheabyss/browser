import Foundation
import HTMLParser

/// One test from an html5lib-tests `tokenizer/*.test` file. The format is described in
/// `Suites/html5lib-tests/tokenizer/README.md`.
struct HTML5LibTokenizerCase {
  struct InitialState {
    var name: String
    var state: HTMLTokenizerState
  }

  enum Failure: Error {
    case malformed(String)
  }

  var description: String
  var input: String
  /// The input as UTF-16 code units, for a `doubleEscaped` test, whose escapes can name a lone
  /// surrogate. Such a test is tokenized from these, as a script's string would be.
  var inputUnits: [UInt16]?
  var initialStates: [InitialState]
  var lastStartTagName: String?
  var expectedTokens: [HTML5LibToken]
  var expectedErrors: [HTMLParseError]

  /// Every test in the file at `url`.
  static func load(from url: URL) throws -> [HTML5LibTokenizerCase] {
    let json = try JSONSerialization.jsonObject(with: Data(contentsOf: url))
    guard let file = json as? [String: Any], let tests = file["tests"] as? [[String: Any]] else {
      throw Failure.malformed("no tests in \(url.lastPathComponent)")
    }
    return try tests.map { try HTML5LibTokenizerCase(json: $0) }
  }

  init(json: [String: Any]) throws {
    guard
      let description = json["description"] as? String,
      let input = json["input"] as? String,
      let output = json["output"] as? [[Any]]
    else {
      throw Failure.malformed("test without description, input, or output")
    }
    let isDoubleEscaped = json["doubleEscaped"] as? Bool ?? false
    let unescape = isDoubleEscaped ? Self.unescape : { $0 }
    let stateNames = json["initialStates"] as? [String] ?? ["Data state"]
    let errors = json["errors"] as? [[String: Any]] ?? []

    self.description = description
    self.input = unescape(input)
    self.inputUnits = isDoubleEscaped ? Self.unescapedUnits(input) : nil
    self.initialStates = try stateNames.map { try Self.initialState(named: $0) }
    self.lastStartTagName = json["lastStartTag"] as? String
    self.expectedTokens = try output.map { try HTML5LibToken(json: $0, unescape: unescape) }
    self.expectedErrors = try errors.map { try Self.parseError(json: $0) }
  }

  /// Runs the tokenizer from `state`. Returns `nil` when it produces exactly the expected
  /// tokens and errors, and otherwise what it produced instead.
  func mismatch(from state: HTMLTokenizerState) -> String? {
    var tokenizer = inputUnits.map { HTMLTokenizer(utf16: $0) } ?? HTMLTokenizer(input)
    tokenizer.switchState(to: state)
    tokenizer.lastStartTagName = lastStartTagName
    // Only foreign content can be in a CDATA section, so a test that starts in one implies it.
    tokenizer.isCDATASectionAllowed = state == .cdataSection
    var tokens: [HTMLToken] = []
    while let token = tokenizer.nextToken() {
      tokens.append(token)
    }
    let actualTokens = HTML5LibToken.coalescing(tokens)
    let actualErrors = tokenizer.takeParseErrors()
    if actualTokens != expectedTokens {
      return "tokens \(actualTokens), expected \(expectedTokens)"
    }
    if actualErrors != expectedErrors {
      return "errors \(actualErrors), expected \(expectedErrors)"
    }
    return nil
  }

  private static func initialState(named name: String) throws -> InitialState {
    let states: [String: HTMLTokenizerState] = [
      "CDATA section state": .cdataSection,
      "Data state": .data,
      "PLAINTEXT state": .plaintext,
      "RAWTEXT state": .rawtext,
      "RCDATA state": .rcdata,
      "Script data state": .scriptData,
    ]
    guard let state = states[name] else {
      throw Failure.malformed("unknown initial state \(name)")
    }
    return InitialState(name: name, state: state)
  }

  private static func parseError(json: [String: Any]) throws -> HTMLParseError {
    guard
      let code = json["code"] as? String,
      let line = json["line"] as? Int,
      let column = json["col"] as? Int
    else {
      throw Failure.malformed("unknown parse error \(json)")
    }
    return HTMLParseError(code: HTMLParseErrorCode(rawValue: code), line: line, column: column)
  }

  /// Replaces each `\uHHHH` with the UTF-16 code unit it names, as `doubleEscaped` tests
  /// require. A lone surrogate cannot be held in a Swift string and becomes U+FFFD, as the
  /// tokenizer's UTF-16 input makes it.
  private static func unescape(_ text: String) -> String {
    String(decoding: unescapedUnits(text), as: UTF16.self)
  }

  /// The UTF-16 code units of `text` with each `\uHHHH` replaced by the code unit it names.
  private static func unescapedUnits(_ text: String) -> [UInt16] {
    var units: [UInt16] = []
    var remaining = Substring(text)
    while let escape = remaining.firstRange(of: /\\u([0-9A-Fa-f]{4})/) {
      units.append(contentsOf: remaining[..<escape.lowerBound].utf16)
      let digits = remaining[escape].dropFirst(2)
      units.append(UInt16(digits, radix: 16) ?? 0xFFFD)
      remaining = remaining[escape.upperBound...]
    }
    units.append(contentsOf: remaining.utf16)
    return units
  }
}
