import Infra

// The states that read the attributes of a tag.
extension HTMLTokenizer {
  enum AttributeState: Equatable, Sendable {
    case afterAttributeName
    case afterAttributeValueQuoted
    case attributeName
    case attributeValueDoubleQuoted
    case attributeValueSingleQuoted
    case attributeValueUnquoted
    case beforeAttributeName
    case beforeAttributeValue
  }

  mutating func step(_ state: AttributeState) {
    switch state {
    case .afterAttributeName: stepAfterAttributeName()
    case .afterAttributeValueQuoted: stepAfterAttributeValueQuoted()
    case .attributeName: stepAttributeName()
    case .attributeValueDoubleQuoted: stepAttributeValueQuoted(quote: "\"")
    case .attributeValueSingleQuoted: stepAttributeValueQuoted(quote: "'")
    case .attributeValueUnquoted: stepAttributeValueUnquoted()
    case .beforeAttributeName: stepBeforeAttributeName()
    case .beforeAttributeValue: stepBeforeAttributeValue()
    }
  }

  // https://html.spec.whatwg.org/multipage/parsing.html#before-attribute-name-state
  private mutating func stepBeforeAttributeName() {
    switch consume() {
    case "\t", "\n", "\u{C}", " ": break
    case "/", ">", nil: reconsume(in: .attribute(.afterAttributeName))
    case "=":
      report("unexpected-equals-sign-before-attribute-name")
      tag.startAttribute()
      tag.attributeName = "="
      state = .attribute(.attributeName)
    default:
      tag.startAttribute()
      reconsume(in: .attribute(.attributeName))
    }
  }

  // https://html.spec.whatwg.org/multipage/parsing.html#attribute-name-state
  private mutating func stepAttributeName() {
    switch consume() {
    case "\t", "\n", "\u{C}", " ", "/", ">", nil:
      leaveAttributeName()
      reconsume(in: .attribute(.afterAttributeName))
    case "=":
      leaveAttributeName()
      state = .attribute(.beforeAttributeValue)
    case "\0":
      report("unexpected-null-character")
      tag.attributeName.unicodeScalars.append(.replacementCharacter)
    case let scalar?:
      if scalar == "\"" || scalar == "'" || scalar == "<" {
        report("unexpected-character-in-attribute-name")
      }
      tag.attributeName.unicodeScalars.append(scalar.asciiLowercased)
    }
  }

  /// "When the user agent leaves the attribute name state", the attribute's name is compared
  /// to the tag's other attributes, and a repeated one is a parse error.
  private mutating func leaveAttributeName() {
    if tag.closeAttributeName() {
      report("duplicate-attribute")
    }
  }

  // https://html.spec.whatwg.org/multipage/parsing.html#after-attribute-name-state
  private mutating func stepAfterAttributeName() {
    switch consume() {
    case "\t", "\n", "\u{C}", " ": break
    case "/": state = .tag(.selfClosingStartTag)
    case "=": state = .attribute(.beforeAttributeValue)
    case ">":
      state = .text(.data)
      emitCurrentTag()
    case nil:
      report("eof-in-tag")
      emitEndOfFile()
    default:
      tag.startAttribute()
      reconsume(in: .attribute(.attributeName))
    }
  }

  // https://html.spec.whatwg.org/multipage/parsing.html#before-attribute-value-state
  private mutating func stepBeforeAttributeValue() {
    switch consume() {
    case "\t", "\n", "\u{C}", " ": break
    case "\"": state = .attribute(.attributeValueDoubleQuoted)
    case "'": state = .attribute(.attributeValueSingleQuoted)
    case ">":
      report("missing-attribute-value")
      state = .text(.data)
      emitCurrentTag()
    default: reconsume(in: .attribute(.attributeValueUnquoted))
    }
  }

  // https://html.spec.whatwg.org/multipage/parsing.html#attribute-value-(double-quoted)-state
  // https://html.spec.whatwg.org/multipage/parsing.html#attribute-value-(single-quoted)-state
  private mutating func stepAttributeValueQuoted(quote: Unicode.Scalar) {
    switch consume() {
    case quote: state = .attribute(.afterAttributeValueQuoted)
    case "&": startCharacterReference()
    case "\0":
      report("unexpected-null-character")
      tag.attributeValue.unicodeScalars.append(.replacementCharacter)
    case nil:
      report("eof-in-tag")
      emitEndOfFile()
    case let scalar?: tag.attributeValue.unicodeScalars.append(scalar)
    }
  }

  // https://html.spec.whatwg.org/multipage/parsing.html#attribute-value-(unquoted)-state
  private mutating func stepAttributeValueUnquoted() {
    switch consume() {
    case "\t", "\n", "\u{C}", " ": state = .attribute(.beforeAttributeName)
    case "&": startCharacterReference()
    case ">":
      state = .text(.data)
      emitCurrentTag()
    case "\0":
      report("unexpected-null-character")
      tag.attributeValue.unicodeScalars.append(.replacementCharacter)
    case nil:
      report("eof-in-tag")
      emitEndOfFile()
    case let scalar?:
      if scalar == "\"" || scalar == "'" || scalar == "<" || scalar == "=" || scalar == "`" {
        report("unexpected-character-in-unquoted-attribute-value")
      }
      tag.attributeValue.unicodeScalars.append(scalar)
    }
  }

  // https://html.spec.whatwg.org/multipage/parsing.html#after-attribute-value-(quoted)-state
  private mutating func stepAfterAttributeValueQuoted() {
    switch consume() {
    case "\t", "\n", "\u{C}", " ": state = .attribute(.beforeAttributeName)
    case "/": state = .tag(.selfClosingStartTag)
    case ">":
      state = .text(.data)
      emitCurrentTag()
    case nil:
      report("eof-in-tag")
      emitEndOfFile()
    default:
      report("missing-whitespace-between-attributes")
      reconsume(in: .attribute(.beforeAttributeName))
    }
  }
}
