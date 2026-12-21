/// What `element.style` and `CSS.supports()` need from a style engine: parsing and
/// serializing declarations, and which properties and values it supports.
///
/// The engine keeps an element's declarations in its `style` attribute and rewrites the
/// attribute with ``serialize(_:)`` after each change. The page supplies the parser, with
/// the style engine it renders with, so that neither this seam nor a script engine parses
/// CSS.
///
/// https://drafts.csswg.org/cssom/#the-cssstyledeclaration-interface
public protocol StyleDeclarationParsing {
  /// The declarations a block's text gives, such as a `style` attribute's: shorthands
  /// expanded into their longhands, invalid declarations dropped, and a later declaration
  /// of a property replacing an earlier one.
  ///
  /// https://drafts.csswg.org/cssom/#parse-a-css-declaration-block
  func declarations(in text: String) -> [StyleDeclaration]

  /// The declarations setting `property` to `value` gives, none of them important: one for
  /// a longhand or custom property, one per longhand for a shorthand. Nil when the property
  /// is not supported or the value does not parse as one of it, so `setProperty()` does
  /// nothing.
  ///
  /// https://drafts.csswg.org/cssom/#dom-cssstyledeclaration-setproperty
  func declarations(setting property: String, to value: String) -> [StyleDeclaration]?

  /// The longhands `property` sets: itself for a longhand or custom property, its longhands
  /// for a shorthand, and none when the property is not supported.
  func longhands(of property: String) -> [String]

  /// What `getPropertyValue()` returns for `property` from `declarations`: a longhand's
  /// value, a shorthand serialized from its longhands, or empty when the block cannot give
  /// one.
  ///
  /// https://drafts.csswg.org/cssom/#dom-cssstyledeclaration-getpropertyvalue
  func value(of property: String, in declarations: [StyleDeclaration]) -> String

  /// The block serialized, as `cssText` returns it, with shorthands where its longhands
  /// allow.
  ///
  /// https://drafts.csswg.org/cssom/#serialize-a-css-declaration-block
  func serialize(_ declarations: [StyleDeclaration]) -> String

  /// `CSS.supports(property, value)`.
  ///
  /// https://drafts.csswg.org/css-conditional-3/#dom-css-supports
  func supports(property: String, value: String) -> Bool

  /// `CSS.supports(conditionText)`: whether the text, as an `@supports` condition (or a
  /// declaration without its parentheses), is true.
  ///
  /// https://drafts.csswg.org/css-conditional-3/#dom-css-supports-conditiontext
  func supports(condition: String) -> Bool
}
