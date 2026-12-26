import HTMLParser
import Testing

/// Tree construction with a parser sanitizer configuration: what the configuration does not
/// allow is left out as the tree is built.
@Suite struct SanitizingTreeBuilderTests {
  /// Parses `markup` as the children of a `div` and writes the tree in html5lib's format.
  static func fragment(_ markup: String, _ sanitizer: FakeSanitizerConfiguration) throws -> String {
    let builder = HTMLTreeBuilder(
      fragment: markup,
      context: HTMLFragmentContext(localName: "div"),
      sanitizer: sanitizer
    )
    return try HTML5LibTreeSerializer.serialize(TreeRecorder.record(builder).root)
  }

  @Test func removesAnElementAndWhatIsInsideIt() throws {
    let sanitizer = FakeSanitizerConfiguration(removedElements: ["script"])

    let tree = try Self.fragment("a<script><b>x</b></script>b", sanitizer)

    #expect(tree == #"| "ab""#)
  }

  @Test func replacesAnElementWithItsChildren() throws {
    let sanitizer = FakeSanitizerConfiguration(replacedElements: ["b"])

    let tree = try Self.fragment("a<b>x<i>y</i></b>c", sanitizer)

    #expect(
      tree == """
        | "ax"
        | <i>
        |   "y"
        | "c"
        """
    )
  }

  @Test func dropsAttributesTheConfigurationDoesNotAllow() throws {
    let sanitizer = FakeSanitizerConfiguration(removedAttributes: ["onclick"])

    let tree = try Self.fragment(#"<p onclick="x" title="t">"#, sanitizer)

    #expect(
      tree == """
        | <p>
        |   title="t"
        """
    )
  }

  @Test func dropsCommentsWhenTheConfigurationDoesNotAllowThem() throws {
    let sanitizer = FakeSanitizerConfiguration(allowsComments: false)

    let tree = try Self.fragment("a<!--c-->b", sanitizer)

    #expect(tree == #"| "ab""#)
  }

  @Test func dropsProcessingInstructionsWithATargetItDoesNotAllow() throws {
    let sanitizer = FakeSanitizerConfiguration(allowedProcessingInstructionTargets: ["kept"])

    let tree = try Self.fragment("<?kept a?><?dropped b?>", sanitizer)

    #expect(tree == "| <?kept a?>")
  }

  @Test func leavesOutARemovedTemplateAndItsContents() throws {
    let sanitizer = FakeSanitizerConfiguration(removedElements: ["template"])

    let tree = try Self.fragment("<template>x</template>y", sanitizer)

    #expect(tree == #"| "y""#)
  }

  @Test func dropsAttributesOfARepeatedBodyTheConfigurationDoesNotAllow() throws {
    let sanitizer = FakeSanitizerConfiguration(removedAttributes: ["onclick"])
    let builder = HTMLTreeBuilder(#"<body><body onclick="x" title="y">"#, sanitizer: sanitizer)

    let tree = try HTML5LibTreeSerializer.serialize(TreeRecorder.record(builder).root)

    #expect(
      tree == """
        | <html>
        |   <head>
        |   <body>
        |     title="y"
        """
    )
  }

  @Test func doesNotNameAFormReplacedWithItsChildrenAsFormOwner() {
    let sanitizer = FakeSanitizerConfiguration(replacedElements: ["form"])
    let builder = HTMLTreeBuilder("<form><input>", sanitizer: sanitizer)

    let input = HTMLTreeBuilderTests.events(from: builder).compactMap { event in
      if case .createElement(_, let description) = event, description.localName == "input" {
        return description
      }
      return nil
    }

    #expect(input.count == 1)
    #expect(input.first?.formOwner == nil)
  }
}
