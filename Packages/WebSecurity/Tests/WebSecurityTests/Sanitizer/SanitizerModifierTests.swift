import Infra
import Testing

@testable import WebSecurity

/// The `Sanitizer` methods, with cases from web-platform-tests'
/// `sanitizer-api/sanitizer-modifiers.html`. Each test calls the methods in order and checks
/// what each returned.
@Suite struct SanitizerModifierTests {
  private let example = "http://example.org/"

  private func configure(_ input: SanitizerConfigInput) throws -> SanitizerConfig {
    try #require(SanitizerConfig(configuring: input, permissiveDefaults: true))
  }

  private func names(_ list: [SanitizerName]?) -> [String]? {
    list?.map { name in name.namespace.map { "\($0) \(name.name)" } ?? name.name }
  }

  @Test func allowAttributeAddsToTheGlobalAllowList() throws {
    var config = try configure(SanitizerConfigInput(attributes: []))

    let changes = [
      config.allowAttribute(.string("id")),
      config.allowAttribute(.dictionary(name: "id", namespace: nil)),
      config.allowAttribute(.dictionary(name: "id", namespace: example)),
    ]

    #expect(changes == [true, false, true])
    #expect(names(config.attributes) == ["id", "\(example) id"])
  }

  @Test func allowAttributeTakesItOutOfTheGlobalRemoveList() throws {
    var config = try configure(SanitizerConfigInput(removeAttributes: [.string("title")]))

    let changes = [
      config.allowAttribute(.string("id")),
      config.allowAttribute(.dictionary(name: "title", namespace: example)),
      config.allowAttribute(.string("title")),
    ]

    #expect(changes == [false, false, true])
    #expect(config.removeAttributes == [])
  }

  @Test func allowAttributeTakesItOutOfTheElementsOwnLists() throws {
    var config = try configure(
      SanitizerConfigInput(
        elements: [
          SanitizerElementInput(
            name: .string("id"),
            attributes: [.string("href"), .dictionary(name: "title", namespace: example)])
        ],
        attributes: []))

    let changed = config.allowAttribute(.dictionary(name: "title", namespace: example))

    #expect(changed)
    #expect(names(config.elements?.first?.attributes) == ["href"])
  }

  @Test func removeAttributeAddsToTheGlobalRemoveList() throws {
    var config = try configure(SanitizerConfigInput())

    let changes = [config.removeAttribute(.string("id")), config.removeAttribute(.string("id"))]

    #expect(changes == [true, false])
    #expect(names(config.removeAttributes) == ["id"])
  }

  @Test func allowElementWithARemoveListOnlyTakesItOut() throws {
    var config = try configure(SanitizerConfigInput(removeElements: [.string("p")]))

    let changes = [
      config.allowElement(SanitizerElementInput(name: .string("div"))),
      config.allowElement(SanitizerElementInput(name: .string("p"), attributes: [.string("id")])),
      config.allowElement(SanitizerElementInput(name: .string("p"))),
    ]

    #expect(changes == [false, false, true])
    #expect(config.removeElements == [])
  }

  @Test func allowElementReplacesTheElementsEntry() throws {
    var config = try configure(SanitizerConfigInput(elements: []))

    let changes = [
      config.allowElement(SanitizerElementInput(name: .string("p"))),
      config.allowElement(SanitizerElementInput(name: .string("p"))),
      config.allowElement(SanitizerElementInput(name: .string("p"), attributes: [.string("id")])),
    ]

    #expect(changes == [true, false, true])
    #expect(config.elements?.count == 1)
    #expect(names(config.elements?.first?.attributes) == ["id"])
  }

  @Test func removeAndReplaceMoveAnElementBetweenLists() throws {
    var config = try configure(
      SanitizerConfigInput(elements: [SanitizerElementInput(name: .string("b"))]))

    let changes = [
      config.replaceElementWithChildren(.string("b")),
      config.replaceElementWithChildren(.string("b")),
      config.replaceElementWithChildren(.string("html")),
      config.removeElement(.string("b")),
    ]

    #expect(changes == [true, false, false, true])
    #expect(config.elements == [])
    #expect(config.replaceWithChildrenElements == [])
  }

  @Test func setDataAttributesNeedsAGlobalAllowList() throws {
    var withoutAllowList = try configure(SanitizerConfigInput())
    var withAllowList = try configure(
      SanitizerConfigInput(attributes: [.string("data-x"), .string("id")], dataAttributes: false))

    let changes = [
      withoutAllowList.setDataAttributes(true),
      withAllowList.setDataAttributes(true),
      withAllowList.setDataAttributes(true),
    ]

    #expect(changes == [false, true, false])
    #expect(names(withAllowList.attributes) == ["id"])
  }

  @Test func processingInstructionsCommentsAndURLs() throws {
    var config = try configure(SanitizerConfigInput())

    let changes = [
      config.removeProcessingInstruction("xml-stylesheet"),
      config.removeProcessingInstruction("xml-stylesheet"),
      config.allowProcessingInstruction("xml-stylesheet"),
      config.setComments(false),
      config.setComments(false),
      config.setJavascriptURLs(false),
    ]

    #expect(changes == [true, false, true, true, false, true])
    #expect(config.removeProcessingInstructions == [])
  }
}
