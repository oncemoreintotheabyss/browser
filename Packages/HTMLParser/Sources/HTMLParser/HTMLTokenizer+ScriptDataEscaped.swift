import Infra

// The states inside a `<!--` escape in script data.
extension HTMLTokenizer {
  enum ScriptDataEscapedState: Equatable, Sendable {
    case scriptDataEscaped
    case scriptDataEscapedDash
    case scriptDataEscapedDashDash
    case scriptDataEscapedEndTagName
    case scriptDataEscapedEndTagOpen
    case scriptDataEscapedLessThanSign
  }

  mutating func step(_ state: ScriptDataEscapedState) {
    switch state {
    case .scriptDataEscaped: stepScriptDataEscaped()
    case .scriptDataEscapedDash: stepScriptDataEscapedDash()
    case .scriptDataEscapedDashDash: stepScriptDataEscapedDashDash()
    // https://html.spec.whatwg.org/multipage/parsing.html#script-data-escaped-end-tag-name-state
    case .scriptDataEscapedEndTagName:
      stepEndTagName(fallback: .script(.escaped(.scriptDataEscaped)))
    // https://html.spec.whatwg.org/multipage/parsing.html#script-data-escaped-end-tag-open-state
    case .scriptDataEscapedEndTagOpen:
      stepEndTagOpen(
        nameState: .script(.escaped(.scriptDataEscapedEndTagName)),
        fallback: .script(.escaped(.scriptDataEscaped))
      )
    case .scriptDataEscapedLessThanSign: stepScriptDataEscapedLessThanSign()
    }
  }

  // https://html.spec.whatwg.org/multipage/parsing.html#script-data-escaped-state
  private mutating func stepScriptDataEscaped() {
    switch consume() {
    case "-":
      state = .script(.escaped(.scriptDataEscapedDash))
      emitCharacter("-")
    case "<": state = .script(.escaped(.scriptDataEscapedLessThanSign))
    case "\0": emitReplacementForNull()
    case nil: emitEndOfFileInScriptComment()
    case let scalar?: emitCharacter(scalar)
    }
  }

  // https://html.spec.whatwg.org/multipage/parsing.html#script-data-escaped-dash-state
  private mutating func stepScriptDataEscapedDash() {
    switch consume() {
    case "-":
      state = .script(.escaped(.scriptDataEscapedDashDash))
      emitCharacter("-")
    case "<": state = .script(.escaped(.scriptDataEscapedLessThanSign))
    case "\0":
      state = .script(.escaped(.scriptDataEscaped))
      emitReplacementForNull()
    case nil: emitEndOfFileInScriptComment()
    case let scalar?:
      state = .script(.escaped(.scriptDataEscaped))
      emitCharacter(scalar)
    }
  }

  // https://html.spec.whatwg.org/multipage/parsing.html#script-data-escaped-dash-dash-state
  private mutating func stepScriptDataEscapedDashDash() {
    switch consume() {
    case "-": emitCharacter("-")
    case "<": state = .script(.escaped(.scriptDataEscapedLessThanSign))
    case ">":
      state = .text(.scriptData)
      emitCharacter(">")
    case "\0":
      state = .script(.escaped(.scriptDataEscaped))
      emitReplacementForNull()
    case nil: emitEndOfFileInScriptComment()
    case let scalar?:
      state = .script(.escaped(.scriptDataEscaped))
      emitCharacter(scalar)
    }
  }

  // https://html.spec.whatwg.org/multipage/parsing.html#script-data-escaped-less-than-sign-state
  private mutating func stepScriptDataEscapedLessThanSign() {
    switch consume() {
    case "/":
      temporaryBuffer.removeAll(keepingCapacity: true)
      state = .script(.escaped(.scriptDataEscapedEndTagOpen))
    case let scalar? where scalar.isASCIIAlpha:
      temporaryBuffer.removeAll(keepingCapacity: true)
      emitCharacter("<")
      reconsume(in: .script(.doubleEscaped(.scriptDataDoubleEscapeStart)))
    default:
      emitCharacter("<")
      reconsume(in: .script(.escaped(.scriptDataEscaped)))
    }
  }

  /// "This is an eof-in-script-html-comment-like-text parse error. Emit an end-of-file token."
  mutating func emitEndOfFileInScriptComment() {
    report("eof-in-script-html-comment-like-text")
    emitEndOfFile()
  }
}
