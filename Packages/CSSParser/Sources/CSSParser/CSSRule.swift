/// A rule of CSS Syntax Level 3, section 5.2 "CSS Parsing Results".
public enum CSSRule: Sendable, Hashable {
  /// An at-rule, such as `@media` or `@import`.
  case atRule(CSSAtRule)
  /// A run of declarations between the child rules of a block. The
  /// specification calls it a list of declarations and has it become a
  /// nested declarations rule; inside an at-rule, what it means is up to
  /// that at-rule.
  case nestedDeclarations([CSSDeclaration])
  /// A qualified rule: a prelude and a block. Most are style rules.
  case qualifiedRule(CSSQualifiedRule)
}
