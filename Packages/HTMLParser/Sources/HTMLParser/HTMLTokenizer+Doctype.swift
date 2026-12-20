import Infra

// The states that read a DOCTYPE up to its name and the PUBLIC or SYSTEM keyword after it.
extension HTMLTokenizer {
  enum DoctypeState: Equatable, Sendable {
    case afterDoctypeName
    case afterDoctypePublicKeyword
    case afterDoctypeSystemKeyword
    case beforeDoctypeName
    case bogusDoctype
    case doctype
    case doctypeName
  }

  mutating func step(_ state: DoctypeState) {
    switch state {
    case .afterDoctypeName: stepAfterDoctypeName()
    case .afterDoctypePublicKeyword: stepAfterDoctypePublicKeyword()
    case .afterDoctypeSystemKeyword: stepAfterDoctypeSystemKeyword()
    case .beforeDoctypeName: stepBeforeDoctypeName()
    case .bogusDoctype: stepBogusDoctype()
    case .doctype: stepDoctype()
    case .doctypeName: stepDoctypeName()
    }
  }

  // https://html.spec.whatwg.org/multipage/parsing.html#doctype-state
  private mutating func stepDoctype() {
    switch consume() {
    case "\t", "\n", "\u{C}", " ": state = .doctype(.beforeDoctypeName)
    case ">": reconsume(in: .doctype(.beforeDoctypeName))
    case nil:
      doctype = HTMLDoctype()
      emitDoctypeAtEndOfFile()
    default:
      report("missing-whitespace-before-doctype-name")
      reconsume(in: .doctype(.beforeDoctypeName))
    }
  }

  // https://html.spec.whatwg.org/multipage/parsing.html#before-doctype-name-state
  private mutating func stepBeforeDoctypeName() {
    switch consume() {
    case "\t", "\n", "\u{C}", " ": break
    case "\0":
      report("unexpected-null-character")
      doctype = HTMLDoctype(name: "\u{FFFD}")
      state = .doctype(.doctypeName)
    case ">":
      report("missing-doctype-name")
      doctype = HTMLDoctype(forcesQuirks: true)
      emitCurrentDoctype()
    case nil:
      doctype = HTMLDoctype()
      emitDoctypeAtEndOfFile()
    case let scalar?:
      doctype = HTMLDoctype(name: String(scalar.asciiLowercased))
      state = .doctype(.doctypeName)
    }
  }

  // https://html.spec.whatwg.org/multipage/parsing.html#doctype-name-state
  private mutating func stepDoctypeName() {
    switch consume() {
    case "\t", "\n", "\u{C}", " ": state = .doctype(.afterDoctypeName)
    case ">": emitCurrentDoctype()
    case "\0":
      report("unexpected-null-character")
      doctype.name?.unicodeScalars.append(.replacementCharacter)
    case nil: emitDoctypeAtEndOfFile()
    case let scalar?: doctype.name?.unicodeScalars.append(scalar.asciiLowercased)
    }
  }

  // https://html.spec.whatwg.org/multipage/parsing.html#after-doctype-name-state
  private mutating func stepAfterDoctypeName() {
    switch consume() {
    case "\t", "\n", "\u{C}", " ": break
    case ">": emitCurrentDoctype()
    case nil: emitDoctypeAtEndOfFile()
    default:
      // The keyword starts at the current input character, so look from there.
      input.reconsume()
      if input.isNext("public", ignoringASCIICase: true) {
        input.skip(6)
        state = .doctype(.afterDoctypePublicKeyword)
      } else if input.isNext("system", ignoringASCIICase: true) {
        input.skip(6)
        state = .doctype(.afterDoctypeSystemKeyword)
      } else {
        input.skip(1)
        reportBogusDoctype("invalid-character-sequence-after-doctype-name")
      }
    }
  }

  // https://html.spec.whatwg.org/multipage/parsing.html#after-doctype-public-keyword-state
  private mutating func stepAfterDoctypePublicKeyword() {
    switch consume() {
    case "\t", "\n", "\u{C}", " ": state = .doctypeIdentifier(.beforeDoctypePublicIdentifier)
    case "\"":
      report("missing-whitespace-after-doctype-public-keyword")
      doctype.publicIdentifier = ""
      state = .doctypeIdentifier(.doctypePublicIdentifierDoubleQuoted)
    case "'":
      report("missing-whitespace-after-doctype-public-keyword")
      doctype.publicIdentifier = ""
      state = .doctypeIdentifier(.doctypePublicIdentifierSingleQuoted)
    case ">":
      report("missing-doctype-public-identifier")
      doctype.forcesQuirks = true
      emitCurrentDoctype()
    case nil: emitDoctypeAtEndOfFile()
    default: reportBogusDoctype("missing-quote-before-doctype-public-identifier")
    }
  }

  // https://html.spec.whatwg.org/multipage/parsing.html#after-doctype-system-keyword-state
  private mutating func stepAfterDoctypeSystemKeyword() {
    switch consume() {
    case "\t", "\n", "\u{C}", " ": state = .doctypeIdentifier(.beforeDoctypeSystemIdentifier)
    case "\"":
      report("missing-whitespace-after-doctype-system-keyword")
      doctype.systemIdentifier = ""
      state = .doctypeIdentifier(.doctypeSystemIdentifierDoubleQuoted)
    case "'":
      report("missing-whitespace-after-doctype-system-keyword")
      doctype.systemIdentifier = ""
      state = .doctypeIdentifier(.doctypeSystemIdentifierSingleQuoted)
    case ">":
      report("missing-doctype-system-identifier")
      doctype.forcesQuirks = true
      emitCurrentDoctype()
    case nil: emitDoctypeAtEndOfFile()
    default: reportBogusDoctype("missing-quote-before-doctype-system-identifier")
    }
  }

  // https://html.spec.whatwg.org/multipage/parsing.html#bogus-doctype-state
  private mutating func stepBogusDoctype() {
    switch consume() {
    case ">": emitCurrentDoctype()
    case "\0": report("unexpected-null-character")
    case nil:
      emit(.doctype(doctype))
      emitEndOfFile()
    default: break
    }
  }

  /// "Switch to the data state. Emit the current DOCTYPE token."
  mutating func emitCurrentDoctype() {
    state = .text(.data)
    emit(.doctype(doctype))
  }

  /// "This is an eof-in-doctype parse error. Set the current DOCTYPE token's force-quirks
  /// flag to on. Emit the current DOCTYPE token. Emit an end-of-file token."
  mutating func emitDoctypeAtEndOfFile() {
    report("eof-in-doctype")
    doctype.forcesQuirks = true
    emit(.doctype(doctype))
    emitEndOfFile()
  }

  /// "This is a ... parse error. Set the current DOCTYPE token's force-quirks flag to on.
  /// Reconsume in the bogus DOCTYPE state."
  mutating func reportBogusDoctype(_ code: HTMLParseErrorCode) {
    report(code)
    doctype.forcesQuirks = true
    reconsume(in: .doctype(.bogusDoctype))
  }
}
