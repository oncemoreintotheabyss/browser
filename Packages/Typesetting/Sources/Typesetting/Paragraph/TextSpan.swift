/// A piece of a paragraph's text in one font: the text of one inline box,
/// or of the part of one between two others. Or, instead of text, one
/// atomic inline.
public struct TextSpan: Sendable, Hashable {
  /// The text. For a span that holds an atomic inline, U+FFFC OBJECT
  /// REPLACEMENT CHARACTER, whatever it is set to: the object stands in the
  /// paragraph's text as that one character.
  public var text: String

  /// The font the text asks for. A span that holds an atomic inline has no
  /// text to draw, and its font counts toward nothing.
  public var font: FontRequest

  /// The atomic inline the span holds instead of text, if any.
  public var atomicInline: AtomicInline?

  /// CSS `letter-spacing`, in CSS pixels: room added between typographic
  /// character units. CSS Text 3 §7.2: half of it goes on each side of a
  /// unit, but none at the start or end of a line, so between two units
  /// the room is the average of theirs. A run of atomic inlines is one
  /// unit, and invisible formatting characters are none.
  public var letterSpacing: Double = 0

  /// CSS `word-spacing`, in CSS pixels: room added to each word separator
  /// (U+0020, U+00A0, U+1361, U+10100, U+10101, U+1039F, U+1091F), half
  /// on each side, as CSS Text 3 §7.1 says.
  public var wordSpacing: Double = 0

  /// CSS `tab-size`: a tab in the span advances to the next multiple of
  /// this from the line's left edge, or the one after when the next is
  /// nearer than half the advance of "0" (CSS Text 3 §4.2). Zero draws
  /// tabs as nothing.
  public var tabSize = TabSize.spaces(8)

  /// CSS `font-feature-settings`: OpenType features turned on or off while
  /// the span is shaped, a later setting of a tag winning. Non-zero
  /// ``letterSpacing`` also turns optional ligatures off, unless these
  /// turn them on again.
  public var fontFeatures: [FontFeature] = []

  /// Creates a span of text.
  public init(
    text: String,
    font: FontRequest,
    letterSpacing: Double = 0,
    wordSpacing: Double = 0,
    tabSize: TabSize = .spaces(8),
    fontFeatures: [FontFeature] = []
  ) {
    self.text = text
    self.font = font
    self.letterSpacing = letterSpacing
    self.wordSpacing = wordSpacing
    self.tabSize = tabSize
    self.fontFeatures = fontFeatures
  }

  /// Creates a span that holds an atomic inline: an image, an inline
  /// block, an inline table.
  ///
  /// - Parameters:
  ///   - atomicInline: The object.
  ///   - font: The font of the box the object is in. It decides nothing
  ///     today; it is here so that every span has one.
  public init(atomicInline: AtomicInline, font: FontRequest) {
    self.text = Self.objectReplacementCharacter
    self.font = font
    self.atomicInline = atomicInline
  }

  /// The character an atomic inline stands as in the paragraph's text.
  static let objectReplacementCharacter = "\u{FFFC}"

  /// The text the span contributes to its paragraph.
  var paragraphText: String {
    atomicInline == nil ? text : Self.objectReplacementCharacter
  }
}
