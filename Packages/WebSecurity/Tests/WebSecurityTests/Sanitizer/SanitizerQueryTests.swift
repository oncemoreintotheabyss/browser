import Infra
import Testing

@testable import WebSecurity

/// The questions the HTML parser asks a parser sanitizer configuration.
@Suite struct SanitizerQueryTests {
  private let html = String.htmlNamespace
  private let svg = String.svgNamespace

  private func safeDefault() throws -> SanitizerConfig {
    try #require(SanitizerConfig.forParsing(.builtInSafeDefault, safe: true))
  }

  private func allows(
    _ config: SanitizerConfig, _ attribute: String, _ value: String, on element: String,
    namespace: String? = nil, elementNamespace: String = .htmlNamespace
  ) -> Bool {
    config.allowsAttribute(
      localName: attribute, namespace: namespace, value: value, elementLocalName: element,
      elementNamespace: elementNamespace)
  }

  @Test func theDefaultKeepsSafeElementsAndRemovesTheRest() throws {
    let config = try safeDefault()

    #expect(config.action(forElement: "p", namespace: html) == .keep)
    #expect(config.action(forElement: "script", namespace: html) == .remove)
    #expect(config.action(forElement: "img", namespace: html) == .remove)
    #expect(config.action(forElement: "svg", namespace: svg) == .keep)
    #expect(!config.allowsComments)
    #expect(!config.allowsProcessingInstruction(target: "xml-stylesheet"))
  }

  @Test func replaceWithChildrenComesFirst() throws {
    let config = try #require(
      SanitizerConfig(
        configuring: SanitizerConfigInput(replaceWithChildrenElements: [.string("b")]),
        permissiveDefaults: true))

    #expect(config.action(forElement: "b", namespace: html) == .replaceWithChildren)
    #expect(config.action(forElement: "b", namespace: svg) == .keep)
  }

  @Test func theDefaultKeepsAnElementsOwnAndGlobalAttributes() throws {
    let config = try safeDefault()

    #expect(allows(config, "href", "https://example.org/", on: "a"))
    #expect(allows(config, "title", "x", on: "p"))
    #expect(!allows(config, "href", "https://example.org/", on: "p"))
    #expect(!allows(config, "onclick", "x", on: "p"))
    #expect(!allows(config, "data-x", "x", on: "p"))
  }

  @Test func javascriptURLsAreRemovedFromNavigatingAttributes() throws {
    let config = try safeDefault()

    #expect(!allows(config, "href", " JavaScript:alert(1)", on: "a"))
    #expect(!allows(config, "href", "javascript:x", on: "a", elementNamespace: svg))
    #expect(
      !allows(config, "href", "javascript:x", on: "mi", elementNamespace: .mathMLNamespace))
  }

  @Test func javascriptURLsStayWhenTheConfigurationAllowsThem() throws {
    let config = try #require(
      SanitizerConfig(configuring: SanitizerConfigInput(), permissiveDefaults: true))

    #expect(allows(config, "href", "javascript:x", on: "a"))
    #expect(allows(config, "onclick", "x", on: "p"))
  }

  @Test func animationsCannotTargetAnHref() throws {
    let config = try #require(
      SanitizerConfig(
        configuring: SanitizerConfigInput(javascriptURLs: false), permissiveDefaults: true))

    #expect(!allows(config, "attributeName", "href", on: "animate", elementNamespace: svg))
    #expect(allows(config, "attributeName", "fill", on: "animate", elementNamespace: svg))
    #expect(allows(config, "attributeName", "href", on: "animate"))
  }

  @Test func dataAttributesNeedTheSetting() throws {
    let input = SanitizerConfigInput(attributes: [], dataAttributes: true)
    let config = try #require(SanitizerConfig(configuring: input, permissiveDefaults: true))

    #expect(allows(config, "data-x", "1", on: "p"))
    #expect(!allows(config, "data-x", "1", on: "p", namespace: html))
    #expect(!allows(config, "id", "1", on: "p"))
  }
}
