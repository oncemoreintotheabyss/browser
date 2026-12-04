/// `width`, `height`, their minimums and maximums, and the flow-relative
/// sizes: CSS Sizing 3, section 3, and CSS Logical Properties 1, section 4.1.
enum SizeProperties {
  static let height = PropertyDefinition.longhand(.height, ValueGrammar.preferredSize)
  static let maxHeight = PropertyDefinition.longhand(.maxHeight, ValueGrammar.maximumSize)
  static let maxWidth = PropertyDefinition.longhand(.maxWidth, ValueGrammar.maximumSize)
  static let minHeight = PropertyDefinition.longhand(.minHeight, ValueGrammar.minimumSize)
  static let minWidth = PropertyDefinition.longhand(.minWidth, ValueGrammar.minimumSize)
  static let width = PropertyDefinition.longhand(.width, ValueGrammar.preferredSize)

  static let blockSize = PropertyDefinition.logical(.blockSize, ValueGrammar.preferredSize)
  static let inlineSize = PropertyDefinition.logical(.inlineSize, ValueGrammar.preferredSize)
  static let maxBlockSize = PropertyDefinition.logical(
    .maximumBlockSize, ValueGrammar.maximumSize)
  static let maxInlineSize = PropertyDefinition.logical(
    .maximumInlineSize, ValueGrammar.maximumSize)
  static let minBlockSize = PropertyDefinition.logical(
    .minimumBlockSize, ValueGrammar.minimumSize)
  static let minInlineSize = PropertyDefinition.logical(
    .minimumInlineSize, ValueGrammar.minimumSize)
}
