import DOM
import DocumentParser
import HTMLParser
import Testing

/// A parser sanitizer configuration of plain lists of names, standing in for the real one,
/// which WebSecurity owns.
struct ListSanitizer: HTMLSanitizerConfiguration {
  var removedElements: Set<String> = []
  var replacedElements: Set<String> = []
  var allowsComments = true

  func action(forElementNamed localName: String, namespace: HTMLNamespace) -> HTMLSanitizerAction {
    if replacedElements.contains(localName) { return .replaceWithChildren }
    return removedElements.contains(localName) ? .remove : .keep
  }

  func allowsAttribute(
    _ attribute: HTMLTreeAttribute,
    onElementNamed localName: String,
    namespace: HTMLNamespace
  ) -> Bool {
    !attribute.localName.hasPrefix("on")
  }

  func allowsProcessingInstruction(target: String) -> Bool { false }
}

/// Parsing with a parser sanitizer configuration, as `setHTML()` and `parseHTML()` do.
@Suite struct SanitizedParsingTests {
  @Test func aFragmentIsSanitizedAsItIsParsed() throws {
    var tree = DocumentTree()
    let document = tree.parseDocument("<div>old</div>")
    let division = try #require(tree.dom.elements(withTagName: "div", in: document).first)
    let sanitizer = ListSanitizer(removedElements: ["script"], replacedElements: ["b"])

    tree.parseFragment(
      #"a<b onclick="x">b</b>c<script>d</script>e<i onclick="y">f</i>"#,
      into: division,
      sanitizer: sanitizer
    )

    #expect(
      tree.html5libFormat(of: division) == """
        | "abce"
        | <i>
        |   "f"
        """
    )
    #expect(tree.dom.children(of: division).count == 2)
  }

  @Test func aDocumentIsSanitizedAsItIsParsed() {
    var tree = DocumentTree()
    let sanitizer = ListSanitizer(allowsComments: false)

    let document = tree.parseDocument("<!--c--><p onclick=x>Hi<!--d-->", sanitizer: sanitizer)

    #expect(
      tree.html5libFormat(of: document) == """
        | <html>
        |   <head>
        |   <body>
        |     <p>
        |       "Hi"
        """
    )
  }
}
