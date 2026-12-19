import Infra

// The states that read a character reference, such as `&amp;` or `&#x20AC;`, on behalf of
// the state that met the `&`: the return state.
extension HTMLTokenizer {
  enum CharacterReferenceState: Equatable, Sendable {
    case ambiguousAmpersand
    case characterReference
    case decimalCharacterReference
    case hexadecimalCharacterReference
    case hexadecimalCharacterReferenceStart
    case namedCharacterReference
    case numericCharacterReference
    case numericCharacterReferenceEnd
  }

  mutating func step(_ state: CharacterReferenceState) {
    switch state {
    case .ambiguousAmpersand: stepAmbiguousAmpersand()
    case .characterReference: stepCharacterReference()
    case .decimalCharacterReference: stepDecimalCharacterReference()
    case .hexadecimalCharacterReference: stepHexadecimalCharacterReference()
    case .hexadecimalCharacterReferenceStart: stepHexadecimalCharacterReferenceStart()
    case .namedCharacterReference: stepNamedCharacterReference()
    case .numericCharacterReference: stepNumericCharacterReference()
    case .numericCharacterReferenceEnd: stepNumericCharacterReferenceEnd()
    }
  }

  /// "Set the return state to [the current] state. Switch to the character reference state."
  mutating func startCharacterReference() {
    returnState = state
    state = .characterReference(.characterReference)
  }

  // https://html.spec.whatwg.org/multipage/parsing.html#character-reference-state
  private mutating func stepCharacterReference() {
    temporaryBuffer.removeAll(keepingCapacity: true)
    temporaryBuffer.append("&")
    switch consume() {
    case let scalar? where scalar.isASCIIAlphanumeric:
      reconsume(in: .characterReference(.namedCharacterReference))
    case "#":
      temporaryBuffer.append("#")
      state = .characterReference(.numericCharacterReference)
    default:
      flushCodePointsConsumedAsCharacterReference()
      reconsume(in: returnState)
    }
  }

  // https://html.spec.whatwg.org/multipage/parsing.html#named-character-reference-state
  private mutating func stepNamedCharacterReference() {
    let candidate = namedCharacterReferenceCandidate()
    guard let match = NamedCharacterReferences.longestMatch(in: candidate) else {
      flushCodePointsConsumedAsCharacterReference()
      state = .characterReference(.ambiguousAmpersand)
      return
    }
    input.skip(match.name.unicodeScalars.count)
    temporaryBuffer.append(contentsOf: match.name.unicodeScalars)
    let endsWithSemicolon = match.name.hasSuffix(";")
    if !endsWithSemicolon {
      // "For historical reasons", `&copy=` and `&copy2` in an attribute value are left alone.
      let next = input.peek() ?? " "
      if isCharacterReferenceInAttribute && (next == "=" || next.isASCIIAlphanumeric) {
        flushCodePointsConsumedAsCharacterReference()
        state = returnState
        return
      }
      reportAtNextInputCharacter("missing-semicolon-after-character-reference")
    }
    temporaryBuffer.removeAll(keepingCapacity: true)
    temporaryBuffer.append(contentsOf: match.replacement.unicodeScalars)
    flushCodePointsConsumedAsCharacterReference()
    state = returnState
  }

  /// The next input characters that could be part of a name: letters and digits, up to and
  /// including a semicolon, and no more of them than the longest name has.
  private func namedCharacterReferenceCandidate() -> String {
    var candidate = ""
    var offset = 0
    while offset < NamedCharacterReferences.longestNameLength, let scalar = input.peek(offset) {
      guard scalar.isASCIIAlphanumeric || scalar == ";" else { break }
      candidate.unicodeScalars.append(scalar)
      offset += 1
      if scalar == ";" { break }
    }
    return candidate
  }

  // https://html.spec.whatwg.org/multipage/parsing.html#ambiguous-ampersand-state
  private mutating func stepAmbiguousAmpersand() {
    switch consume() {
    case let scalar? where scalar.isASCIIAlphanumeric:
      if isCharacterReferenceInAttribute {
        tag.attributeValue.unicodeScalars.append(scalar)
      } else {
        emitCharacter(scalar)
      }
    case ";":
      report("unknown-named-character-reference")
      reconsume(in: returnState)
    default: reconsume(in: returnState)
    }
  }

  // https://html.spec.whatwg.org/multipage/parsing.html#numeric-character-reference-state
  private mutating func stepNumericCharacterReference() {
    characterReferenceCode = 0
    switch consume() {
    case let scalar? where scalar == "x" || scalar == "X":
      temporaryBuffer.append(scalar)
      state = .characterReference(.hexadecimalCharacterReferenceStart)
    case let scalar? where scalar.isASCIIDigit:
      reconsume(in: .characterReference(.decimalCharacterReference))
    default:
      report("absence-of-digits-in-numeric-character-reference")
      flushCodePointsConsumedAsCharacterReference()
      reconsume(in: returnState)
    }
  }

  // https://html.spec.whatwg.org/multipage/parsing.html#hexadecimal-character-reference-start-state
  private mutating func stepHexadecimalCharacterReferenceStart() {
    switch consume() {
    case let scalar? where scalar.isASCIIHexDigit:
      reconsume(in: .characterReference(.hexadecimalCharacterReference))
    default:
      report("absence-of-digits-in-numeric-character-reference")
      flushCodePointsConsumedAsCharacterReference()
      reconsume(in: returnState)
    }
  }

  // https://html.spec.whatwg.org/multipage/parsing.html#hexadecimal-character-reference-state
  private mutating func stepHexadecimalCharacterReference() {
    switch consume() {
    case let scalar? where scalar.isASCIIDigit:
      appendToCharacterReferenceCode(scalar.value - 0x30, base: 16)
    case let scalar? where "A"..."F" ~= scalar:
      appendToCharacterReferenceCode(scalar.value - 0x37, base: 16)
    case let scalar? where "a"..."f" ~= scalar:
      appendToCharacterReferenceCode(scalar.value - 0x57, base: 16)
    case ";": state = .characterReference(.numericCharacterReferenceEnd)
    default:
      report("missing-semicolon-after-character-reference")
      reconsume(in: .characterReference(.numericCharacterReferenceEnd))
    }
  }

  // https://html.spec.whatwg.org/multipage/parsing.html#decimal-character-reference-state
  private mutating func stepDecimalCharacterReference() {
    switch consume() {
    case let scalar? where scalar.isASCIIDigit:
      appendToCharacterReferenceCode(scalar.value - 0x30, base: 10)
    case ";": state = .characterReference(.numericCharacterReferenceEnd)
    default:
      report("missing-semicolon-after-character-reference")
      reconsume(in: .characterReference(.numericCharacterReferenceEnd))
    }
  }

  /// "Multiply the character reference code by [the base]. Add [the digit]." Anything past
  /// the last code point is out of range whatever follows, so the code stops growing there
  /// and cannot overflow.
  private mutating func appendToCharacterReferenceCode(_ digit: UInt32, base: UInt32) {
    let code = characterReferenceCode * base + digit
    characterReferenceCode = min(code, 0x110000)
  }

  // https://html.spec.whatwg.org/multipage/parsing.html#numeric-character-reference-end-state
  private mutating func stepNumericCharacterReferenceEnd() {
    let scalar = NumericCharacterReference(code: characterReferenceCode)
    if let error = scalar.error {
      reportAtNextInputCharacter(error)
    }
    temporaryBuffer.removeAll(keepingCapacity: true)
    temporaryBuffer.append(scalar.replacement)
    flushCodePointsConsumedAsCharacterReference()
    state = returnState
  }

  /// "A character reference is said to be consumed as part of an attribute if the return
  /// state is either attribute value (double-quoted) state, attribute value (single-quoted)
  /// state, or attribute value (unquoted) state."
  var isCharacterReferenceInAttribute: Bool {
    switch returnState {
    case .attribute(.attributeValueDoubleQuoted): true
    case .attribute(.attributeValueSingleQuoted): true
    case .attribute(.attributeValueUnquoted): true
    default: false
    }
  }

  /// "Flush code points consumed as a character reference": the temporary buffer goes to the
  /// current attribute's value, or out as character tokens.
  mutating func flushCodePointsConsumedAsCharacterReference() {
    if isCharacterReferenceInAttribute {
      tag.attributeValue.unicodeScalars.append(contentsOf: temporaryBuffer)
    } else {
      for scalar in temporaryBuffer {
        emitCharacter(scalar)
      }
    }
  }
}
