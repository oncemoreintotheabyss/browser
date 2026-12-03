// The states that look for the end of script data and for the start of a `<!--` escape.
extension HTMLTokenizer {
  enum ScriptDataState: Equatable, Sendable {
    case doubleEscaped(ScriptDataDoubleEscapedState)
    case escaped(ScriptDataEscapedState)
    case scriptDataEndTagName
    case scriptDataEndTagOpen
    case scriptDataEscapeStart
    case scriptDataEscapeStartDash
    case scriptDataLessThanSign
  }

  mutating func step(_ state: ScriptDataState) {
    switch state {
    case .doubleEscaped(let state): step(state)
    case .escaped(let state): step(state)
    // https://html.spec.whatwg.org/multipage/parsing.html#script-data-end-tag-name-state
    case .scriptDataEndTagName: stepEndTagName(fallback: .text(.scriptData))
    // https://html.spec.whatwg.org/multipage/parsing.html#script-data-end-tag-open-state
    case .scriptDataEndTagOpen:
      stepEndTagOpen(nameState: .script(.scriptDataEndTagName), fallback: .text(.scriptData))
    case .scriptDataEscapeStart: stepScriptDataEscapeStart()
    case .scriptDataEscapeStartDash: stepScriptDataEscapeStartDash()
    case .scriptDataLessThanSign: stepScriptDataLessThanSign()
    }
  }

  // https://html.spec.whatwg.org/multipage/parsing.html#script-data-less-than-sign-state
  private mutating func stepScriptDataLessThanSign() {
    switch consume() {
    case "/":
      temporaryBuffer.removeAll(keepingCapacity: true)
      state = .script(.scriptDataEndTagOpen)
    case "!":
      state = .script(.scriptDataEscapeStart)
      emitCharacter("<")
      emitCharacter("!")
    default:
      emitCharacter("<")
      reconsume(in: .text(.scriptData))
    }
  }

  // https://html.spec.whatwg.org/multipage/parsing.html#script-data-escape-start-state
  private mutating func stepScriptDataEscapeStart() {
    switch consume() {
    case "-":
      state = .script(.scriptDataEscapeStartDash)
      emitCharacter("-")
    default: reconsume(in: .text(.scriptData))
    }
  }

  // https://html.spec.whatwg.org/multipage/parsing.html#script-data-escape-start-dash-state
  private mutating func stepScriptDataEscapeStartDash() {
    switch consume() {
    case "-":
      state = .script(.escaped(.scriptDataEscapedDashDash))
      emitCharacter("-")
    default: reconsume(in: .text(.scriptData))
    }
  }
}
