import HTMLParser
import Testing

/// The parser set up for a text file: a `pre` element holding the text, parsed in the
/// PLAINTEXT state (https://html.spec.whatwg.org/multipage/document-lifecycle.html#read-text).
@Suite struct HTMLTreeBuilderPlainTextTests {
  static func tree(of text: String) throws -> String {
    HTML5LibTreeSerializer.serialize(try TreeRecorder.record(HTMLTreeBuilder(plainText: text)).root)
  }

  @Test func putsTheTextInAPreElement() throws {
    let expected = """
      | <html>
      |   <head>
      |   <body>
      |     <pre>
      |       "a <b>&amp; </pre>"
      """
    #expect(try Self.tree(of: "a <b>&amp; </pre>") == expected)
  }

  @Test func keepsALeadingNewline() throws {
    // The line feed after the `pre` start tag is the synthesized one, so the text's own stays.
    #expect(try Self.tree(of: "\nx").hasSuffix("|       \"\nx\""))
  }

  @Test func normalizesNewlinesAndReplacesNull() throws {
    #expect(try Self.tree(of: "a\r\nb\u{0}").hasSuffix("|       \"a\nb\u{FFFD}\""))
  }

  @Test func isInQuirksModeAsADocumentWithoutADoctype() throws {
    let recorder = try TreeRecorder.record(HTMLTreeBuilder(plainText: "<!DOCTYPE html>"))

    #expect(recorder.documentMode == .quirks)
  }

  @Test func makesOnlyThePreElementForEmptyText() throws {
    #expect(try Self.tree(of: "").hasSuffix("|     <pre>"))
  }
}
