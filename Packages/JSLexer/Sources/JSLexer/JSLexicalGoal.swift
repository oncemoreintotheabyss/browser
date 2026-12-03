/// The goal symbol of the lexical grammar to use for the next token.
///
/// ECMAScript cannot be tokenized without syntactic context: a `/` is a division operator or the start
/// of a regular expression, and a `}` is a punctuator or the resumption of a template. The parser knows
/// which, and says so with one of these each time it asks for a token.
///
/// `InputElementHashbangOrRegExp`, the goal for the very start of a Script or Module, has no case: the
/// lexer recognizes a hashbang comment by itself when it is at offset 0.
public enum JSLexicalGoal: Sendable, Hashable, CaseIterable {
  /// `InputElementDiv`: `/` and `/=` are punctuators, `}` is a punctuator.
  case inputElementDiv

  /// `InputElementRegExp`: `/` starts a regular expression literal, `}` is a punctuator.
  case inputElementRegExp

  /// `InputElementRegExpOrTemplateTail`: `/` starts a regular expression literal, `}` resumes a template.
  case inputElementRegExpOrTemplateTail

  /// `InputElementTemplateTail`: `/` and `/=` are punctuators, `}` resumes a template.
  case inputElementTemplateTail

  /// Whether a `/` starts a `RegularExpressionLiteral` under this goal.
  public var allowsRegularExpression: Bool {
    self == .inputElementRegExp || self == .inputElementRegExpOrTemplateTail
  }

  /// Whether a `}` starts a `TemplateMiddle` or `TemplateTail` under this goal.
  public var allowsTemplateTail: Bool {
    self == .inputElementTemplateTail || self == .inputElementRegExpOrTemplateTail
  }
}
