/// A qualified rule of CSS Syntax Level 3, section 5.2 "CSS Parsing
/// Results": a prelude and a `{}`-block.
///
/// Most qualified rules are style rules, where the prelude is a selector
/// list. The parser does not parse the prelude.
public struct CSSQualifiedRule: Sendable, Hashable {
  /// The component values before the block.
  public var prelude: [CSSComponentValue]

  /// The declarations at the start of the block, before its first child
  /// rule.
  public var declarations: [CSSDeclaration]

  /// The rules nested in the block, in source order. Declarations that come
  /// after a child rule are a ``CSSRule/nestedDeclarations(_:)`` here.
  public var childRules: [CSSRule]

  /// Where the rule is in the text that was parsed, from the start of its
  /// prelude to the end of its block, as offsets into that text's UTF-8
  /// view.
  public var sourceRange: Range<Int>

  public init(
    prelude: [CSSComponentValue],
    declarations: [CSSDeclaration] = [],
    childRules: [CSSRule] = [],
    sourceRange: Range<Int>
  ) {
    self.prelude = prelude
    self.declarations = declarations
    self.childRules = childRules
    self.sourceRange = sourceRange
  }
}
