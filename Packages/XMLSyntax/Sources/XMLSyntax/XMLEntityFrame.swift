/// An internal entity whose replacement text the tokenizer is reading as content.
struct XMLEntityFrame: Sendable {
  /// The text the tokenizer goes back to at the end of the replacement text.
  var outerScanner: XMLScanner
  /// Where the reference was, in the document for the outermost entity.
  var reference: XMLSourcePosition
  /// Elements opened in the replacement text and not yet closed: an entity's content must
  /// nest properly (https://www.w3.org/TR/xml/#wf-entities).
  var openElements = 0
}
