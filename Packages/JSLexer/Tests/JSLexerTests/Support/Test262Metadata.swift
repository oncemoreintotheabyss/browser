/// The parts of a test262 test's front matter that matter to a lexer.
///
/// The front matter is YAML between `/*---` and `---*/`. Only two top-level keys are read, in the one
/// shape test262 writes them: `flags: [a, b]` and `negative:` followed by an indented `phase:` line.
struct Test262Metadata: Equatable {
  /// The `flags` list, such as `module`, `raw`, `onlyStrict`.
  var flags: [String] = []

  /// The `phase` of the `negative` entry: `parse`, `resolution`, or `runtime`. `nil` for a positive test.
  var negativePhase: String?

  /// Whether the source is a Module rather than a Script.
  var isModule: Bool { flags.contains("module") }

  /// Whether the test expects a SyntaxError before any code runs.
  var isNegativeSyntax: Bool { negativePhase == "parse" }

  init(source: String) {
    guard let start = source.firstRange(of: "/*---"), let end = source.firstRange(of: "---*/")
    else { return }
    guard start.upperBound <= end.lowerBound else { return }
    var isInNegative = false
    for line in source[start.upperBound..<end.lowerBound].split(whereSeparator: \.isNewline) {
      let isTopLevel = line.first.map { !$0.isWhitespace } ?? false
      if isTopLevel {
        isInNegative = line.hasPrefix("negative:")
        if line.hasPrefix("flags:") {
          flags = Self.list(in: line)
        }
      } else if isInNegative, let phase = Self.value(in: line, forKey: "phase:") {
        negativePhase = phase
      }
    }
  }

  /// The items of a YAML flow sequence on one line: `key: [a, b]` gives `["a", "b"]`.
  private static func list(in line: Substring) -> [String] {
    guard let open = line.firstIndex(of: "["), let close = line.lastIndex(of: "]"), open < close
    else { return [] }
    return line[line.index(after: open)..<close]
      .split(separator: ",")
      .map { String($0.filter { !$0.isWhitespace }) }
  }

  /// The scalar after `key` on an indented line, or `nil` if the line has another key.
  private static func value(in line: Substring, forKey key: String) -> String? {
    let trimmed = line.drop(while: \.isWhitespace)
    guard trimmed.hasPrefix(key) else { return nil }
    return String(trimmed.dropFirst(key.count).filter { !$0.isWhitespace })
  }
}
