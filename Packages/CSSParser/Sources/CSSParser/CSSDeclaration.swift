/// A declaration of CSS Syntax Level 3, section 5.2 "CSS Parsing Results":
/// a name, a value, and an important flag.
///
/// The parser does not know which names are properties or descriptors, so a
/// declaration with an unknown name is still a declaration here.
public struct CSSDeclaration: Sendable, Hashable {
  /// The name before the `:`, with escapes resolved. It is not lowercased.
  public var name: String

  /// The value: the component values after the `:`, without whitespace at
  /// either end and without the `!important`.
  public var value: [CSSComponentValue]

  /// The specification's important flag: whether the value ended in
  /// `!important`.
  public var isImportant: Bool

  /// The specification's "original text": the source text of the value.
  /// Only the declaration of a custom property, one whose name starts with
  /// `--`, has it.
  public var originalText: String?

  /// Where the declaration is in the text that was parsed, from its name to
  /// the end of its value or of its `!important`, as offsets into that
  /// text's UTF-8 view.
  public var sourceRange: Range<Int>

  public init(
    name: String,
    value: [CSSComponentValue],
    isImportant: Bool = false,
    originalText: String? = nil,
    sourceRange: Range<Int>
  ) {
    self.name = name
    self.value = value
    self.isImportant = isImportant
    self.originalText = originalText
    self.sourceRange = sourceRange
  }
}
