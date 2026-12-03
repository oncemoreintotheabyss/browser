/// The kinds of token the lexical grammar produces.
public enum JSTokenKind: Sendable, Equatable {
  /// The end of the source text. Asking for another token after this one returns it again.
  case endOfFile

  /// An `IdentifierName`: an identifier, a keyword, or a reserved word. Which of those it is depends on
  /// where it appears, so the parser decides; `JSIdentifierName.keyword` saves it the string comparison.
  case identifierName(JSIdentifierName)

  /// A `NumericLiteral`, including BigInt and legacy octal forms.
  case numericLiteral(JSNumericLiteral)

  /// A `PrivateIdentifier` such as `#field`. The name does not include the `#`.
  case privateIdentifier(JSIdentifierName)

  /// A `Punctuator`, `DivPunctuator`, or `RightBracePunctuator`.
  case punctuator(JSPunctuator)

  /// A `RegularExpressionLiteral`. Only produced under a goal symbol that allows one.
  case regularExpressionLiteral(JSRegularExpressionLiteral)

  /// A `StringLiteral`.
  case stringLiteral(JSStringLiteral)

  /// A `NoSubstitutionTemplate`, `TemplateHead`, `TemplateMiddle`, or `TemplateTail`.
  case template(JSTemplateElement)
}
