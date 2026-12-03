/// Spec: "Template Literal Lexical Components".
extension JSLexer {
  /// Scans one piece of a template at `offset`, which is at a `` ` `` (a `NoSubstitutionTemplate` or
  /// `TemplateHead`) or at a `}` (a `TemplateMiddle` or `TemplateTail`).
  mutating func scanTemplate() throws(JSLexicalError) -> JSTemplateElement {
    let start = position
    let isFirst = source[offset] == ASCII.backtick
    offset += 1
    let contentStart = offset
    var cooked: [UInt16] = []
    var isCookedValid = true
    while let byte = peek() {
      let isLast = byte == ASCII.backtick
      if isLast || (byte == ASCII.dollarSign && peek(1) == ASCII.leftBrace) {
        let raw = templateRawValue(from: contentStart)
        offset += isLast ? 1 : 2
        return JSTemplateElement(
          position: Self.templatePosition(isFirst: isFirst, isLast: isLast),
          cooked: isCookedValid ? cooked : nil,
          raw: raw
        )
      }
      switch byte {
      case ASCII.backslash:
        let outcome = scanEscapeSequence(into: &cooked, isInTemplate: true)
        isCookedValid = isCookedValid && outcome == .valid
      case ASCII.carriageReturn:
        // <CR><LF> and <CR> are both cooked to <LF>.
        _ = consumeLineTerminatorSequence()
        cooked.append(UInt16(ASCII.lineFeed))
      default:
        appendSourceCharacter(to: &cooked)
      }
    }
    throw JSLexicalError(kind: .unterminatedTemplate, position: start)
  }

  private static func templatePosition(isFirst: Bool, isLast: Bool) -> JSTemplateElement.Position {
    if isFirst {
      isLast ? .noSubstitution : .head
    } else {
      isLast ? .tail : .middle
    }
  }

  /// The Template Raw Value of the source from `start` to `offset`: the text as written, as UTF-16,
  /// with <CR><LF> and <CR> replaced by <LF>.
  private func templateRawValue(from start: Int) -> [UInt16] {
    var raw: [UInt16] = []
    raw.reserveCapacity(offset - start)
    var isAfterCarriageReturn = false
    for codeUnit in text(from: start, to: offset).utf16 {
      let isLineFeedOfPair = isAfterCarriageReturn && codeUnit == UInt16(ASCII.lineFeed)
      isAfterCarriageReturn = codeUnit == UInt16(ASCII.carriageReturn)
      if !isLineFeedOfPair {
        raw.append(isAfterCarriageReturn ? UInt16(ASCII.lineFeed) : codeUnit)
      }
    }
    return raw
  }
}
