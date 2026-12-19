import Infra

// The states inside a `<script>` that is itself inside a `<!--` escape in script data.
extension HTMLTokenizer {
  enum ScriptDataDoubleEscapedState: Equatable, Sendable {
    case scriptDataDoubleEscapeEnd
    case scriptDataDoubleEscapeStart
    case scriptDataDoubleEscaped
    case scriptDataDoubleEscapedDash
    case scriptDataDoubleEscapedDashDash
    case scriptDataDoubleEscapedLessThanSign
  }

  mutating func step(_ state: ScriptDataDoubleEscapedState) {
    switch state {
    // https://html.spec.whatwg.org/multipage/parsing.html#script-data-double-escape-end-state
    case .scriptDataDoubleEscapeEnd:
      stepScriptDataDoubleEscapeBoundary(
        afterScript: .script(.escaped(.scriptDataEscaped)),
        otherwise: .script(.doubleEscaped(.scriptDataDoubleEscaped))
      )
    // https://html.spec.whatwg.org/multipage/parsing.html#script-data-double-escape-start-state
    case .scriptDataDoubleEscapeStart:
      stepScriptDataDoubleEscapeBoundary(
        afterScript: .script(.doubleEscaped(.scriptDataDoubleEscaped)),
        otherwise: .script(.escaped(.scriptDataEscaped))
      )
    case .scriptDataDoubleEscaped: stepScriptDataDoubleEscaped()
    case .scriptDataDoubleEscapedDash: stepScriptDataDoubleEscapedDash()
    case .scriptDataDoubleEscapedDashDash: stepScriptDataDoubleEscapedDashDash()
    case .scriptDataDoubleEscapedLessThanSign: stepScriptDataDoubleEscapedLessThanSign()
    }
  }

  /// The script data double escape start and end states: both read a tag name into the
  /// temporary buffer and pick the next state by whether that name is "script".
  private mutating func stepScriptDataDoubleEscapeBoundary(afterScript: State, otherwise: State) {
    switch consume() {
    case let scalar? where scalar.isHTMLWhitespace || scalar == "/" || scalar == ">":
      let isScript = temporaryBuffer.elementsEqual("script".unicodeScalars)
      state = isScript ? afterScript : otherwise
      emitCharacter(scalar)
    case let scalar? where scalar.isASCIIAlpha:
      temporaryBuffer.append(scalar.asciiLowercased)
      emitCharacter(scalar)
    default: reconsume(in: otherwise)
    }
  }

  // https://html.spec.whatwg.org/multipage/parsing.html#script-data-double-escaped-state
  private mutating func stepScriptDataDoubleEscaped() {
    switch consume() {
    case "-":
      state = .script(.doubleEscaped(.scriptDataDoubleEscapedDash))
      emitCharacter("-")
    case "<":
      state = .script(.doubleEscaped(.scriptDataDoubleEscapedLessThanSign))
      emitCharacter("<")
    case "\0": emitReplacementForNull()
    case nil: emitEndOfFileInScriptComment()
    case let scalar?: emitCharacter(scalar)
    }
  }

  // https://html.spec.whatwg.org/multipage/parsing.html#script-data-double-escaped-dash-state
  private mutating func stepScriptDataDoubleEscapedDash() {
    switch consume() {
    case "-":
      state = .script(.doubleEscaped(.scriptDataDoubleEscapedDashDash))
      emitCharacter("-")
    case "<":
      state = .script(.doubleEscaped(.scriptDataDoubleEscapedLessThanSign))
      emitCharacter("<")
    case "\0":
      state = .script(.doubleEscaped(.scriptDataDoubleEscaped))
      emitReplacementForNull()
    case nil: emitEndOfFileInScriptComment()
    case let scalar?:
      state = .script(.doubleEscaped(.scriptDataDoubleEscaped))
      emitCharacter(scalar)
    }
  }

  // https://html.spec.whatwg.org/multipage/parsing.html#script-data-double-escaped-dash-dash-state
  private mutating func stepScriptDataDoubleEscapedDashDash() {
    switch consume() {
    case "-": emitCharacter("-")
    case "<":
      state = .script(.doubleEscaped(.scriptDataDoubleEscapedLessThanSign))
      emitCharacter("<")
    case ">":
      state = .text(.scriptData)
      emitCharacter(">")
    case "\0":
      state = .script(.doubleEscaped(.scriptDataDoubleEscaped))
      emitReplacementForNull()
    case nil: emitEndOfFileInScriptComment()
    case let scalar?:
      state = .script(.doubleEscaped(.scriptDataDoubleEscaped))
      emitCharacter(scalar)
    }
  }

  // https://html.spec.whatwg.org/multipage/parsing.html#script-data-double-escaped-less-than-sign-state
  private mutating func stepScriptDataDoubleEscapedLessThanSign() {
    switch consume() {
    case "/":
      temporaryBuffer.removeAll(keepingCapacity: true)
      state = .script(.doubleEscaped(.scriptDataDoubleEscapeEnd))
      emitCharacter("/")
    default: reconsume(in: .script(.doubleEscaped(.scriptDataDoubleEscaped)))
    }
  }
}
