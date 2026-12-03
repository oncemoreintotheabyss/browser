import HTMLParser

/// A token the way html5lib-tests writes its expected output: adjacent character tokens are
/// one string, attributes are unordered, and the end of the file is not listed.
enum HTML5LibToken: Equatable {
  case characters(String)
  case comment(String)
  case doctype(HTMLDoctype)
  case endTag(name: String)
  case processingInstruction(target: String, data: String)
  case startTag(name: String, attributes: [String: String], isSelfClosing: Bool)

  /// Reads one entry of a test's `output` array, such as `["StartTag", "a", {"b": "c"}]`.
  init(json: [Any], unescape: (String) -> String) throws {
    let strings = json.map { ($0 as? String).map(unescape) }
    switch (strings.first ?? nil, json.count) {
    case ("Character", 2): self = .characters(strings[1] ?? "")
    case ("Comment", 2): self = .comment(strings[1] ?? "")
    case ("EndTag", 2): self = .endTag(name: strings[1] ?? "")
    case ("ProcessingInstruction", 3):
      self = .processingInstruction(target: strings[1] ?? "", data: strings[2] ?? "")
    case ("DOCTYPE", 5):
      let isCorrect = json[4] as? Bool ?? true
      self = .doctype(
        HTMLDoctype(
          name: strings[1],
          publicIdentifier: strings[2],
          systemIdentifier: strings[3],
          forcesQuirks: !isCorrect
        )
      )
    case ("StartTag", 3...4):
      let attributes = json[2] as? [String: String] ?? [:]
      self = .startTag(
        name: strings[1] ?? "",
        attributes: attributes.mapValues(unescape),
        isSelfClosing: json.count == 4
      )
    default:
      throw HTML5LibTokenizerCase.Failure.malformed("unknown output token \(json)")
    }
  }

  /// The tokenizer's output in html5lib-tests form.
  static func coalescing(_ tokens: [HTMLToken]) -> [HTML5LibToken] {
    var result: [HTML5LibToken] = []
    for token in tokens {
      switch token {
      case .character(let scalar):
        if case .characters(var text) = result.last {
          text.unicodeScalars.append(scalar)
          result[result.count - 1] = .characters(text)
        } else {
          result.append(.characters(String(scalar)))
        }
      case .comment(let data): result.append(.comment(data))
      case .doctype(let doctype): result.append(.doctype(doctype))
      case .endOfFile: break
      case .endTag(let name): result.append(.endTag(name: name))
      case .processingInstruction(let target, let data):
        result.append(.processingInstruction(target: target, data: data))
      case .startTag(let name, let attributes, let isSelfClosing):
        let pairs = attributes.map { ($0.name, $0.value) }
        let unordered = Dictionary(pairs, uniquingKeysWith: { first, _ in first })
        result.append(.startTag(name: name, attributes: unordered, isSelfClosing: isSelfClosing))
      }
    }
    return result
  }
}
