// The states that read a DOCTYPE's public and system identifiers.
extension HTMLTokenizer {
  enum DoctypeIdentifierState: Equatable, Sendable {
    case afterDoctypePublicIdentifier
    case afterDoctypeSystemIdentifier
    case beforeDoctypePublicIdentifier
    case beforeDoctypeSystemIdentifier
    case betweenDoctypePublicAndSystemIdentifiers
    case doctypePublicIdentifierDoubleQuoted
    case doctypePublicIdentifierSingleQuoted
    case doctypeSystemIdentifierDoubleQuoted
    case doctypeSystemIdentifierSingleQuoted
  }

  mutating func step(_ state: DoctypeIdentifierState) {
    switch state {
    case .afterDoctypePublicIdentifier: stepAfterDoctypePublicIdentifier()
    case .afterDoctypeSystemIdentifier: stepAfterDoctypeSystemIdentifier()
    case .beforeDoctypePublicIdentifier: stepBeforeDoctypePublicIdentifier()
    case .beforeDoctypeSystemIdentifier: stepBeforeDoctypeSystemIdentifier()
    case .betweenDoctypePublicAndSystemIdentifiers:
      stepBetweenDoctypePublicAndSystemIdentifiers()
    case .doctypePublicIdentifierDoubleQuoted: stepDoctypePublicIdentifierQuoted(quote: "\"")
    case .doctypePublicIdentifierSingleQuoted: stepDoctypePublicIdentifierQuoted(quote: "'")
    case .doctypeSystemIdentifierDoubleQuoted: stepDoctypeSystemIdentifierQuoted(quote: "\"")
    case .doctypeSystemIdentifierSingleQuoted: stepDoctypeSystemIdentifierQuoted(quote: "'")
    }
  }

  // https://html.spec.whatwg.org/multipage/parsing.html#before-doctype-public-identifier-state
  private mutating func stepBeforeDoctypePublicIdentifier() {
    switch consume() {
    case "\t", "\n", "\u{C}", " ": break
    case "\"":
      doctype.publicIdentifier = ""
      state = .doctypeIdentifier(.doctypePublicIdentifierDoubleQuoted)
    case "'":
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

  // https://html.spec.whatwg.org/multipage/parsing.html#doctype-public-identifier-(double-quoted)-state
  // https://html.spec.whatwg.org/multipage/parsing.html#doctype-public-identifier-(single-quoted)-state
  private mutating func stepDoctypePublicIdentifierQuoted(quote: Unicode.Scalar) {
    switch consume() {
    case quote: state = .doctypeIdentifier(.afterDoctypePublicIdentifier)
    case "\0":
      report("unexpected-null-character")
      doctype.publicIdentifier?.unicodeScalars.append(.replacementCharacter)
    case ">":
      report("abrupt-doctype-public-identifier")
      doctype.forcesQuirks = true
      emitCurrentDoctype()
    case nil: emitDoctypeAtEndOfFile()
    case let scalar?: doctype.publicIdentifier?.unicodeScalars.append(scalar)
    }
  }

  // https://html.spec.whatwg.org/multipage/parsing.html#after-doctype-public-identifier-state
  private mutating func stepAfterDoctypePublicIdentifier() {
    switch consume() {
    case "\t", "\n", "\u{C}", " ":
      state = .doctypeIdentifier(.betweenDoctypePublicAndSystemIdentifiers)
    case ">": emitCurrentDoctype()
    case "\"":
      report("missing-whitespace-between-doctype-public-and-system-identifiers")
      doctype.systemIdentifier = ""
      state = .doctypeIdentifier(.doctypeSystemIdentifierDoubleQuoted)
    case "'":
      report("missing-whitespace-between-doctype-public-and-system-identifiers")
      doctype.systemIdentifier = ""
      state = .doctypeIdentifier(.doctypeSystemIdentifierSingleQuoted)
    case nil: emitDoctypeAtEndOfFile()
    default: reportBogusDoctype("missing-quote-before-doctype-system-identifier")
    }
  }

  // https://html.spec.whatwg.org/multipage/parsing.html#between-doctype-public-and-system-identifiers-state
  private mutating func stepBetweenDoctypePublicAndSystemIdentifiers() {
    switch consume() {
    case "\t", "\n", "\u{C}", " ": break
    case ">": emitCurrentDoctype()
    case "\"":
      doctype.systemIdentifier = ""
      state = .doctypeIdentifier(.doctypeSystemIdentifierDoubleQuoted)
    case "'":
      doctype.systemIdentifier = ""
      state = .doctypeIdentifier(.doctypeSystemIdentifierSingleQuoted)
    case nil: emitDoctypeAtEndOfFile()
    default: reportBogusDoctype("missing-quote-before-doctype-system-identifier")
    }
  }

  // https://html.spec.whatwg.org/multipage/parsing.html#before-doctype-system-identifier-state
  private mutating func stepBeforeDoctypeSystemIdentifier() {
    switch consume() {
    case "\t", "\n", "\u{C}", " ": break
    case "\"":
      doctype.systemIdentifier = ""
      state = .doctypeIdentifier(.doctypeSystemIdentifierDoubleQuoted)
    case "'":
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

  // https://html.spec.whatwg.org/multipage/parsing.html#doctype-system-identifier-(double-quoted)-state
  // https://html.spec.whatwg.org/multipage/parsing.html#doctype-system-identifier-(single-quoted)-state
  private mutating func stepDoctypeSystemIdentifierQuoted(quote: Unicode.Scalar) {
    switch consume() {
    case quote: state = .doctypeIdentifier(.afterDoctypeSystemIdentifier)
    case "\0":
      report("unexpected-null-character")
      doctype.systemIdentifier?.unicodeScalars.append(.replacementCharacter)
    case ">":
      report("abrupt-doctype-system-identifier")
      doctype.forcesQuirks = true
      emitCurrentDoctype()
    case nil: emitDoctypeAtEndOfFile()
    case let scalar?: doctype.systemIdentifier?.unicodeScalars.append(scalar)
    }
  }

  // https://html.spec.whatwg.org/multipage/parsing.html#after-doctype-system-identifier-state
  private mutating func stepAfterDoctypeSystemIdentifier() {
    switch consume() {
    case "\t", "\n", "\u{C}", " ": break
    case ">": emitCurrentDoctype()
    case nil: emitDoctypeAtEndOfFile()
    default:
      // Unlike the other ways into the bogus DOCTYPE state, this one does not force quirks.
      report("unexpected-character-after-doctype-system-identifier")
      reconsume(in: .doctype(.bogusDoctype))
    }
  }
}
