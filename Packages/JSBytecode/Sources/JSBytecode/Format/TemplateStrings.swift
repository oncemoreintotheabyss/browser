/// The strings of one tagged template, from which GetTemplateObject makes
/// its template object: the cooked strings (nil for a piece with an invalid
/// escape) and the raw strings, as UTF-16 code units.
///
/// ECMA-262 section 13.2.8.4: <https://tc39.es/ecma262/#sec-gettemplateobject>
public struct TemplateStrings: Hashable, Sendable {
  public var cooked: [[UInt16]?]
  public var raw: [[UInt16]]

  public init(cooked: [[UInt16]?], raw: [[UInt16]]) {
    self.cooked = cooked
    self.raw = raw
  }
}
