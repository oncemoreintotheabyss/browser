// The states that produce character tokens from content: data, RCDATA, RAWTEXT, script data,
// PLAINTEXT, and CDATA sections.
extension HTMLTokenizer {
  enum TextState: Equatable, Sendable {
    case cdataSection
    case cdataSectionBracket
    case cdataSectionEnd
    case data
    case plaintext
    case rawtext
    case rcdata
    case scriptData
  }

  mutating func step(_ state: TextState) {
    switch state {
    case .cdataSection: stepCDATASection()
    case .cdataSectionBracket: stepCDATASectionBracket()
    case .cdataSectionEnd: stepCDATASectionEnd()
    case .data: stepData()
    case .plaintext: stepPlaintext()
    case .rawtext: stepRawtext()
    case .rcdata: stepRCDATA()
    case .scriptData: stepScriptData()
    }
  }

  // https://html.spec.whatwg.org/multipage/parsing.html#data-state
  private mutating func stepData() {
    switch consume() {
    case "&": startCharacterReference()
    case "<": state = .tag(.tagOpen)
    case "\0":
      report("unexpected-null-character")
      emitCharacter("\0")
    case nil: emitEndOfFile()
    case let scalar?: emitCharacter(scalar)
    }
  }

  // https://html.spec.whatwg.org/multipage/parsing.html#rcdata-state
  private mutating func stepRCDATA() {
    switch consume() {
    case "&": startCharacterReference()
    case "<": state = .rawText(.rcdataLessThanSign)
    case "\0": emitReplacementForNull()
    case nil: emitEndOfFile()
    case let scalar?: emitCharacter(scalar)
    }
  }

  // https://html.spec.whatwg.org/multipage/parsing.html#rawtext-state
  private mutating func stepRawtext() {
    switch consume() {
    case "<": state = .rawText(.rawtextLessThanSign)
    case "\0": emitReplacementForNull()
    case nil: emitEndOfFile()
    case let scalar?: emitCharacter(scalar)
    }
  }

  // https://html.spec.whatwg.org/multipage/parsing.html#script-data-state
  private mutating func stepScriptData() {
    switch consume() {
    case "<": state = .script(.scriptDataLessThanSign)
    case "\0": emitReplacementForNull()
    case nil: emitEndOfFile()
    case let scalar?: emitCharacter(scalar)
    }
  }

  // https://html.spec.whatwg.org/multipage/parsing.html#plaintext-state
  private mutating func stepPlaintext() {
    switch consume() {
    case "\0": emitReplacementForNull()
    case nil: emitEndOfFile()
    case let scalar?: emitCharacter(scalar)
    }
  }

  // https://html.spec.whatwg.org/multipage/parsing.html#cdata-section-state
  private mutating func stepCDATASection() {
    switch consume() {
    case "]": state = .text(.cdataSectionBracket)
    case nil:
      report("eof-in-cdata")
      emitEndOfFile()
    case let scalar?: emitCharacter(scalar)
    }
  }

  // https://html.spec.whatwg.org/multipage/parsing.html#cdata-section-bracket-state
  private mutating func stepCDATASectionBracket() {
    switch consume() {
    case "]": state = .text(.cdataSectionEnd)
    default:
      emitCharacter("]")
      reconsume(in: .text(.cdataSection))
    }
  }

  // https://html.spec.whatwg.org/multipage/parsing.html#cdata-section-end-state
  private mutating func stepCDATASectionEnd() {
    switch consume() {
    case "]": emitCharacter("]")
    case ">": state = .text(.data)
    default:
      emitCharacter("]")
      emitCharacter("]")
      reconsume(in: .text(.cdataSection))
    }
  }

  /// An unexpected U+0000 in text other than data: a parse error, and U+FFFD in its place.
  mutating func emitReplacementForNull() {
    report("unexpected-null-character")
    emitCharacter(.replacementCharacter)
  }
}
