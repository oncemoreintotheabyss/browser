/// Validates and encodes a piece of fixed text in a pattern string, or
/// throws. https://urlpattern.spec.whatwg.org/#encoding-callback
typealias PatternEncodingCallback = (String) throws(URLPatternError) -> String

/// Parses a pattern string into a part list.
/// https://urlpattern.spec.whatwg.org/#parsing
struct PatternParser {
  private let tokens: [PatternToken]
  private let options: PatternOptions
  private let encodingCallback: PatternEncodingCallback
  private var parts: [PatternPart] = []
  private var pendingFixedValue = ""
  private var index = 0
  private var nextNumericName = 0

  /// https://urlpattern.spec.whatwg.org/#parse-a-pattern-string
  static func parse(
    _ input: String,
    options: PatternOptions,
    encodingCallback: @escaping PatternEncodingCallback
  ) throws(URLPatternError) -> [PatternPart] {
    let tokens = try PatternTokenizer(input, policy: .strict).tokenize()
    var parser = PatternParser(
      tokens: tokens, options: options, encodingCallback: encodingCallback)
    try parser.run()
    return parser.parts
  }

  private init(
    tokens: [PatternToken],
    options: PatternOptions,
    encodingCallback: @escaping PatternEncodingCallback
  ) {
    self.tokens = tokens
    self.options = options
    self.encodingCallback = encodingCallback
  }

  private mutating func run() throws(URLPatternError) {
    while index < tokens.count {
      // `<prefix char><name><regexp><modifier>`, any of them missing.
      let charToken = tryConsume(.char)
      if try addGroup(after: charToken) {
        continue
      }
      // Fixed text is buffered, to be added as one part.
      if let fixedToken = charToken ?? tryConsume(.escapedChar) {
        pendingFixedValue += fixedToken.value
        continue
      }
      // `{<prefix><name><regexp><suffix>}<modifier>`.
      if tryConsume(.open) != nil {
        try addBracedGroup()
        continue
      }
      try maybeAddPartFromPendingFixedValue()
      try consumeRequired(.end)
    }
  }

  /// Adds a part for a matching group that is not in braces, if there is
  /// one next.
  private mutating func addGroup(after charToken: PatternToken?) throws(URLPatternError) -> Bool {
    let nameToken = tryConsume(.name)
    let regexpOrWildcardToken = tryConsumeRegexpOrWildcard(nameToken: nameToken)
    guard nameToken != nil || regexpOrWildcardToken != nil else { return false }
    var prefix = charToken?.value ?? ""
    if !prefix.isEmpty, prefix != options.prefixCodePoint {
      pendingFixedValue += prefix
      prefix = ""
    }
    try maybeAddPartFromPendingFixedValue()
    let modifierToken = tryConsumeModifier()
    try addPart(
      prefix: prefix,
      nameToken: nameToken,
      regexpOrWildcardToken: regexpOrWildcardToken,
      suffix: "",
      modifierToken: modifierToken
    )
    return true
  }

  /// Adds the part for a `{ ... }` group, whose open token was just read.
  private mutating func addBracedGroup() throws(URLPatternError) {
    let prefix = consumeText()
    let nameToken = tryConsume(.name)
    let regexpOrWildcardToken = tryConsumeRegexpOrWildcard(nameToken: nameToken)
    let suffix = consumeText()
    try consumeRequired(.close)
    let modifierToken = tryConsumeModifier()
    try addPart(
      prefix: prefix,
      nameToken: nameToken,
      regexpOrWildcardToken: regexpOrWildcardToken,
      suffix: suffix,
      modifierToken: modifierToken
    )
  }

  /// https://urlpattern.spec.whatwg.org/#try-to-consume-a-token
  private mutating func tryConsume(_ kind: PatternToken.Kind) -> PatternToken? {
    guard index < tokens.count, tokens[index].kind == kind else { return nil }
    index += 1
    return tokens[index - 1]
  }

  /// https://urlpattern.spec.whatwg.org/#try-to-consume-a-modifier-token
  private mutating func tryConsumeModifier() -> PatternToken? {
    tryConsume(.otherModifier) ?? tryConsume(.asterisk)
  }

  /// https://urlpattern.spec.whatwg.org/#try-to-consume-a-regexp-or-wildcard-token
  private mutating func tryConsumeRegexpOrWildcard(nameToken: PatternToken?) -> PatternToken? {
    let token = tryConsume(.regexp)
    if nameToken == nil, token == nil {
      return tryConsume(.asterisk)
    }
    return token
  }

  /// https://urlpattern.spec.whatwg.org/#consume-a-required-token
  @discardableResult
  private mutating func consumeRequired(
    _ kind: PatternToken.Kind
  ) throws(URLPatternError) -> PatternToken {
    guard let token = tryConsume(kind) else {
      let found = index < tokens.count ? tokens[index].value : ""
      throw URLPatternError("The pattern has \"\(found)\" where it cannot be.")
    }
    return token
  }

  /// https://urlpattern.spec.whatwg.org/#consume-text
  private mutating func consumeText() -> String {
    var result = ""
    while let token = tryConsume(.char) ?? tryConsume(.escapedChar) {
      result += token.value
    }
    return result
  }

  /// https://urlpattern.spec.whatwg.org/#maybe-add-a-part-from-the-pending-fixed-value
  private mutating func maybeAddPartFromPendingFixedValue() throws(URLPatternError) {
    guard !pendingFixedValue.isEmpty else { return }
    let encodedValue = try encodingCallback(pendingFixedValue)
    pendingFixedValue = ""
    parts.append(PatternPart(kind: .fixedText, value: encodedValue, modifier: .none))
  }
}

extension PatternParser {
  /// https://urlpattern.spec.whatwg.org/#add-a-part
  private mutating func addPart(
    prefix: String,
    nameToken: PatternToken?,
    regexpOrWildcardToken: PatternToken?,
    suffix: String,
    modifierToken: PatternToken?
  ) throws(URLPatternError) {
    let modifier = Self.modifier(of: modifierToken)
    if nameToken == nil, regexpOrWildcardToken == nil, modifier == .none {
      // A `{foo}` group: plain text, combined with the text around it.
      pendingFixedValue += prefix
      return
    }
    try maybeAddPartFromPendingFixedValue()
    if nameToken == nil, regexpOrWildcardToken == nil {
      // A `{foo}?` group: the modifier keeps it a part of its own.
      guard !prefix.isEmpty else { return }
      let encodedValue = try encodingCallback(prefix)
      parts.append(PatternPart(kind: .fixedText, value: encodedValue, modifier: modifier))
      return
    }
    var part = groupPart(regexpOrWildcardToken: regexpOrWildcardToken, modifier: modifier)
    part.name = nameToken?.value ?? nextName()
    guard !parts.contains(where: { $0.name == part.name }) else {
      throw URLPatternError("The pattern has two groups named \"\(part.name)\".")
    }
    part.prefix = try encodingCallback(prefix)
    part.suffix = try encodingCallback(suffix)
    parts.append(part)
  }

  /// A matching group's part, without its name, prefix, and suffix.
  private func groupPart(
    regexpOrWildcardToken: PatternToken?, modifier: PatternPart.Modifier
  ) -> PatternPart {
    let regexpValue =
      switch regexpOrWildcardToken?.kind {
      case nil: options.segmentWildcardRegexp
      case .asterisk: PatternOptions.fullWildcardRegexp
      default: regexpOrWildcardToken?.value ?? ""
      }
    // A regexp group equal to a wildcard is that wildcard.
    if regexpValue == options.segmentWildcardRegexp {
      return PatternPart(kind: .segmentWildcard, value: "", modifier: modifier)
    }
    if regexpValue == PatternOptions.fullWildcardRegexp {
      return PatternPart(kind: .fullWildcard, value: "", modifier: modifier)
    }
    return PatternPart(kind: .regexp, value: regexpValue, modifier: modifier)
  }

  /// The next automatic name, for a group without one: `0`, `1`, and so on.
  private mutating func nextName() -> String {
    defer { nextNumericName += 1 }
    return String(nextNumericName)
  }

  private static func modifier(of token: PatternToken?) -> PatternPart.Modifier {
    switch token?.value {
    case "*": .zeroOrMore
    case "+": .oneOrMore
    case "?": .optional
    default: .none
    }
  }
}
