/// A parser for the subset of YAML that test262 front matter is written in.
///
/// It reads block mappings nested by indentation, block sequences (`- item`), flow sequences
/// (`[a, b]`, also over several lines), flow mappings (`{a: b}`), block scalars (`|` and `>`), and
/// plain or quoted scalars, which may continue on more deeply indented lines. It does not read
/// anchors, tags, documents, or complex keys: test262 uses none of them.
struct YAMLSubsetParser {
  private struct Line {
    var indent: Int
    var text: Substring
  }

  private var lines: [Line] = []

  private var index = 0

  init(text: String) {
    for rawLine in text.split(omittingEmptySubsequences: false, whereSeparator: \.isNewline) {
      let content = rawLine.drop(while: { $0 == " " })
      lines.append(Line(indent: rawLine.count - content.count, text: content))
    }
  }

  /// The document's value: a mapping for every front matter there is.
  mutating func parse() -> YAMLValue {
    skipBlankLines()
    guard index < lines.count else { return .mapping([:]) }
    return parseNode(indent: lines[index].indent)
  }

  private var isAtBlankLine: Bool {
    lines[index].text.isEmpty || lines[index].text.hasPrefix("#")
  }

  private mutating func skipBlankLines() {
    while index < lines.count, isAtBlankLine {
      index += 1
    }
  }

  private func isSequenceItem(_ text: Substring) -> Bool {
    text == "-" || text.hasPrefix("- ")
  }

  private mutating func parseNode(indent: Int) -> YAMLValue {
    isSequenceItem(lines[index].text) ? parseSequence(indent: indent) : parseMapping(indent: indent)
  }

  private mutating func parseSequence(indent: Int) -> YAMLValue {
    var items: [YAMLValue] = []
    while index < lines.count, lines[index].indent == indent, isSequenceItem(lines[index].text) {
      let item = lines[index].text.dropFirst().drop(while: { $0 == " " })
      index += 1
      items.append(.scalar(Self.scalar(item)))
      skipBlankLines()
    }
    return .sequence(items)
  }

  private mutating func parseMapping(indent: Int) -> YAMLValue {
    var entries: [String: YAMLValue] = [:]
    while index < lines.count, lines[index].indent == indent,
      let (key, rest) = Self.splitKey(lines[index].text)
    {
      index += 1
      entries[key] = parseValue(rest, keyIndent: indent)
      skipBlankLines()
    }
    return .mapping(entries)
  }

  /// `key: rest` split at the first colon that ends a key.
  private static func splitKey(_ text: Substring) -> (String, Substring)? {
    if let colon = text.firstRange(of: ": ") {
      let rest = text[colon.upperBound...].drop(while: { $0 == " " })
      return (String(text[..<colon.lowerBound]), rest)
    }
    guard text.hasSuffix(":") else { return nil }
    return (String(text.dropLast()), text[text.endIndex...])
  }

  /// The value after `key:`, which starts with `rest` and may go on over the following lines.
  private mutating func parseValue(_ rest: Substring, keyIndent: Int) -> YAMLValue {
    switch rest.first {
    case nil:
      return parseNestedValue(keyIndent: keyIndent)
    case "|", ">":
      return .scalar(takeDeeperLines(than: keyIndent, separator: rest.first == "|" ? "\n" : " "))
    case "[", "{":
      var flow = String(rest)
      let close: Character = rest.first == "[" ? "]" : "}"
      while !flow.contains(close), index < lines.count {
        flow += " " + lines[index].text
        index += 1
      }
      return Self.flowValue(flow[...])
    default:
      let continuation = takeDeeperLines(than: keyIndent, separator: " ")
      return .scalar(Self.scalar(rest) + (continuation.isEmpty ? "" : " " + continuation))
    }
  }

  /// The value of a key with nothing after its colon: the block on the lines below, if any.
  private mutating func parseNestedValue(keyIndent: Int) -> YAMLValue {
    skipBlankLines()
    guard index < lines.count else { return .scalar("") }
    let next = lines[index]
    if next.indent > keyIndent || (next.indent == keyIndent && isSequenceItem(next.text)) {
      return parseNode(indent: next.indent)
    }
    return .scalar("")
  }

  /// Takes the lines indented more than `indent`, which belong to the scalar that started above.
  private mutating func takeDeeperLines(than indent: Int, separator: String) -> String {
    var parts: [Substring] = []
    while index < lines.count, lines[index].text.isEmpty || lines[index].indent > indent {
      parts.append(lines[index].text)
      index += 1
    }
    while parts.last?.isEmpty == true {
      parts.removeLast()
    }
    return parts.joined(separator: separator)
  }

  /// A flow sequence `[a, b]` or a flow mapping `{a: b, c: d}` of scalars.
  private static func flowValue(_ text: Substring) -> YAMLValue {
    let isSequence = text.first == "["
    let close = text.lastIndex(of: isSequence ? "]" : "}") ?? text.endIndex
    let items = text[text.index(after: text.startIndex)..<close]
      .split(separator: ",")
      .map { $0.drop(while: { $0 == " " }) }
      .filter { !$0.isEmpty }
    if isSequence {
      return .sequence(items.map { .scalar(scalar($0)) })
    }
    var entries: [String: YAMLValue] = [:]
    for item in items {
      if let (key, rest) = splitKey(item) {
        entries[key] = .scalar(scalar(rest))
      }
    }
    return .mapping(entries)
  }

  /// A scalar without its quotes, its trailing comment, or the white space around it.
  private static func scalar(_ text: Substring) -> String {
    var text = text
    if let quote = text.first, quote == "\"" || quote == "'" {
      let body = text.dropFirst()
      return String(body[..<(body.firstIndex(of: quote) ?? body.endIndex)])
    }
    if let comment = text.firstRange(of: " #") {
      text = text[..<comment.lowerBound]
    }
    while text.last == " " || text.last == "\r" {
      text.removeLast()
    }
    return String(text)
  }
}
