import Infra
import Testing

@testable import WebSecurity

@Suite struct SanitizerConfigTests {
  private let html = String.htmlNamespace
  private let example = "http://example.org/"

  private func configure(_ input: SanitizerConfigInput) -> SanitizerConfig? {
    SanitizerConfig(configuring: input, permissiveDefaults: true)
  }

  @Test func anEmptyConfigurationAllowsEverything() throws {
    let config = try #require(configure(SanitizerConfigInput()))

    #expect(config.elements == nil)
    #expect(config.removeElements == [])
    #expect(config.removeAttributes == [])
    #expect(config.removeProcessingInstructions == [])
    #expect(config.comments)
    #expect(config.javascriptURLs)
    #expect(config.dataAttributes == nil)
  }

  @Test func safeDefaultsAllowNoCommentsAndNoProcessingInstructions() throws {
    let config = try #require(
      SanitizerConfig(configuring: SanitizerConfigInput(), permissiveDefaults: false))

    #expect(!config.comments)
    #expect(!config.javascriptURLs)
    #expect(config.processingInstructions == [])
  }

  @Test func namesAreCanonicalized() throws {
    let config = try #require(
      configure(
        SanitizerConfigInput(
          elements: [SanitizerElementInput(name: .string("div"))],
          replaceWithChildrenElements: [.dictionary(name: "b", namespace: "")],
          attributes: [.string("href"), .dictionary(name: "id", namespace: "")])))

    #expect(
      config.elements == [
        SanitizerElement(name: SanitizerName(name: "div", namespace: html), removeAttributes: [])
      ])
    #expect(config.replaceWithChildrenElements == [SanitizerName(name: "b", namespace: nil)])
    #expect(
      config.attributes == [
        SanitizerName(name: "href", namespace: nil), SanitizerName(name: "id", namespace: nil),
      ])
    #expect(config.dataAttributes == true)
  }

  @Test func contradictionsAndRepeatsAreNotValid() {
    #expect(configure(SanitizerConfigInput(elements: [], removeElements: [])) == nil)
    #expect(configure(SanitizerConfigInput(attributes: [], removeAttributes: [])) == nil)
    #expect(configure(SanitizerConfigInput(removeElements: [.string("p"), .string("p")])) == nil)
    #expect(configure(SanitizerConfigInput(replaceWithChildrenElements: [.string("html")])) == nil)
    #expect(configure(SanitizerConfigInput(removeAttributes: [], dataAttributes: true)) == nil)
    #expect(
      configure(
        SanitizerConfigInput(
          elements: [SanitizerElementInput(name: .string("p"))],
          replaceWithChildrenElements: [.string("p")])) == nil)
    #expect(
      configure(
        SanitizerConfigInput(
          elements: [
            SanitizerElementInput(
              name: .string("p"), attributes: [.string("id")], removeAttributes: [.string("title")])
          ],
          removeAttributes: [])) == nil)
  }

  @Test func theDefaultConfigurationIsValid() throws {
    let config = try #require(configure(.builtInSafeDefault))

    #expect(config.elements?.count == 122)
    #expect(config.attributes?.count == 58)
    #expect(!config.comments)
    #expect(config.dataAttributes == false)
  }

  @Test func getSortsNullNamespacesFirstThenByNamespaceAndName() throws {
    let config = try #require(
      configure(
        SanitizerConfigInput(
          removeElements: [
            .string("p"), .dictionary(name: "a", namespace: example), .string("b"),
            .dictionary(name: "z", namespace: nil),
          ])))

    let names = config.sortedForGet.removeElements?.map { "\($0.namespace ?? "null") \($0.name)" }

    #expect(names == ["null z", "\(example) a", "\(html) b", "\(html) p"])
  }

  @Test func removeUnsafeRemovesTheBaselineElementsAndEventHandlers() throws {
    var config = try #require(configure(SanitizerConfigInput()))

    let changes = [config.removeUnsafe(), config.removeUnsafe()]

    #expect(changes == [true, false])
    #expect(config.removeElements?.count == 8)
    #expect(config.removeAttributes?.allSatisfy { $0.name.hasPrefix("on") } == true)
    #expect(
      config.removeAttributes?.contains(SanitizerName(name: "onclick", namespace: nil)) == true)
    #expect(!config.javascriptURLs)
  }

  @Test func forParsingRemovesUnsafeOnlyWhenSafe() throws {
    let input = SanitizerConfigInput(elements: [SanitizerElementInput(name: .string("script"))])

    let safe = try #require(SanitizerConfig.forParsing(input, safe: true))
    let unsafe = try #require(SanitizerConfig.forParsing(input, safe: false))

    #expect(safe.action(forElement: "script", namespace: html) == .remove)
    #expect(unsafe.action(forElement: "script", namespace: html) == .keep)
  }
}
