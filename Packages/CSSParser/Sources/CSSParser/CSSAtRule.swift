/// An at-rule of CSS Syntax Level 3, section 5.2 "CSS Parsing Results".
///
/// The parser does not know which at-rules exist, so an unknown at-rule is
/// still an at-rule here.
public struct CSSAtRule: Sendable, Hashable {
  /// The name after the `@`, with escapes resolved. It is not lowercased.
  public var name: String

  /// The component values between the name and the block or `;`.
  public var prelude: [CSSComponentValue]

  /// The contents of the at-rule's `{}`-block, in source order, or `nil`
  /// for a statement at-rule, one that ends in a `;` instead of a block.
  ///
  /// A run of declarations in the block is a
  /// ``CSSRule/nestedDeclarations(_:)``. How to read those depends on the
  /// at-rule: `@font-face` treats them all as its descriptors, `@media`
  /// as nested declarations rules.
  public var childRules: [CSSRule]?

  /// Where the at-rule is in the text that was parsed, from its `@` to the
  /// end of its block or its `;`, as offsets into that text's UTF-8 view.
  public var sourceRange: Range<Int>

  public init(
    name: String,
    prelude: [CSSComponentValue],
    childRules: [CSSRule]? = nil,
    sourceRange: Range<Int>
  ) {
    self.name = name
    self.prelude = prelude
    self.childRules = childRules
    self.sourceRange = sourceRange
  }
}
