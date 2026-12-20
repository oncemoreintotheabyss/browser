import Infra

// The states that look for the end tag that closes RCDATA or RAWTEXT, such as `</title>`.
extension HTMLTokenizer {
  enum RawTextState: Equatable, Sendable {
    case rawtextEndTagName
    case rawtextEndTagOpen
    case rawtextLessThanSign
    case rcdataEndTagName
    case rcdataEndTagOpen
    case rcdataLessThanSign
  }

  mutating func step(_ state: RawTextState) {
    switch state {
    // https://html.spec.whatwg.org/multipage/parsing.html#rawtext-end-tag-name-state
    case .rawtextEndTagName: stepEndTagName(fallback: .text(.rawtext))
    // https://html.spec.whatwg.org/multipage/parsing.html#rawtext-end-tag-open-state
    case .rawtextEndTagOpen:
      stepEndTagOpen(nameState: .rawText(.rawtextEndTagName), fallback: .text(.rawtext))
    // https://html.spec.whatwg.org/multipage/parsing.html#rawtext-less-than-sign-state
    case .rawtextLessThanSign:
      stepLessThanSign(endTagOpenState: .rawText(.rawtextEndTagOpen), fallback: .text(.rawtext))
    // https://html.spec.whatwg.org/multipage/parsing.html#rcdata-end-tag-name-state
    case .rcdataEndTagName: stepEndTagName(fallback: .text(.rcdata))
    // https://html.spec.whatwg.org/multipage/parsing.html#rcdata-end-tag-open-state
    case .rcdataEndTagOpen:
      stepEndTagOpen(nameState: .rawText(.rcdataEndTagName), fallback: .text(.rcdata))
    // https://html.spec.whatwg.org/multipage/parsing.html#rcdata-less-than-sign-state
    case .rcdataLessThanSign:
      stepLessThanSign(endTagOpenState: .rawText(.rcdataEndTagOpen), fallback: .text(.rcdata))
    }
  }

  /// The RCDATA and RAWTEXT less-than sign states: the same but for the states they lead to.
  private mutating func stepLessThanSign(endTagOpenState: State, fallback: State) {
    switch consume() {
    case "/":
      temporaryBuffer.removeAll(keepingCapacity: true)
      state = endTagOpenState
    default:
      emitCharacter("<")
      reconsume(in: fallback)
    }
  }

  /// The RCDATA, RAWTEXT, script data, and script data escaped end tag open states: the same
  /// but for the states they lead to.
  mutating func stepEndTagOpen(nameState: State, fallback: State) {
    switch consume() {
    case let scalar? where scalar.isASCIIAlpha:
      tag = TagBuilder(isEndTag: true)
      reconsume(in: nameState)
    default:
      emitCharacter("<")
      emitCharacter("/")
      reconsume(in: fallback)
    }
  }

  /// The RCDATA, RAWTEXT, script data, and script data escaped end tag name states: the same
  /// but for the state they fall back to when the text turns out not to be an end tag.
  mutating func stepEndTagName(fallback: State) {
    switch consume() {
    case let scalar? where scalar.isASCIIAlpha:
      tag.name.unicodeScalars.append(scalar.asciiLowercased)
      temporaryBuffer.append(scalar)
    case let scalar? where scalar.isHTMLWhitespace && isAppropriateEndTag:
      state = .attribute(.beforeAttributeName)
    case "/" where isAppropriateEndTag: state = .tag(.selfClosingStartTag)
    case ">" where isAppropriateEndTag:
      state = .text(.data)
      emitCurrentTag()
    default:
      emitCharacter("<")
      emitCharacter("/")
      for buffered in temporaryBuffer {
        emitCharacter(buffered)
      }
      reconsume(in: fallback)
    }
  }

  /// "An appropriate end tag token is an end tag token whose tag name matches the tag name of
  /// the last start tag to have been emitted from this tokenizer, if any."
  private var isAppropriateEndTag: Bool { tag.name == lastStartTagName }
}
