import DOM
import DocumentParser
import HTMLParser
import ScriptEngineInterface
import Testing

/// Sanitizers that keep the dictionary they were given and only ever allow comments: enough
/// for an engine's tests. The page's own runs HTML's configuration algorithms.
@MainActor
final class CommentsOnlySanitizing: HTMLSanitizing {
  var builtInSafeDefault: SanitizerDictionary {
    SanitizerDictionary(elements: [SanitizerElementDictionary(name: .string("p"))], comments: false)
  }

  func makeSanitizer(_ configuration: SanitizerDictionary, permissiveDefaults: Bool)
    -> (any ScriptSanitizer)?
  {
    guard configuration.elements == nil || configuration.removeElements == nil else { return nil }
    return CommentsOnlySanitizer(configuration)
  }

  func parserConfiguration(_ configuration: SanitizerDictionary, safe: Bool)
    -> (any HTMLSanitizerConfiguration)?
  {
    guard configuration.elements == nil || configuration.removeElements == nil else { return nil }
    return CommentsParserConfiguration(allowsComments: configuration.comments == true && !safe)
  }
}

/// A parser sanitizer configuration that keeps every element and attribute, and comments only
/// when it says so.
struct CommentsParserConfiguration: HTMLSanitizerConfiguration {
  let allowsComments: Bool

  func action(forElementNamed localName: String, namespace: HTMLNamespace) -> HTMLSanitizerAction {
    .keep
  }

  func allowsAttribute(
    _ attribute: HTMLTreeAttribute, onElementNamed localName: String, namespace: HTMLNamespace
  ) -> Bool {
    true
  }

  func allowsProcessingInstruction(target: String) -> Bool { false }
}

@MainActor
final class CommentsOnlySanitizer: ScriptSanitizer {
  var configuration: SanitizerDictionary

  init(_ configuration: SanitizerDictionary) {
    self.configuration = configuration
  }

  func allowElement(_ element: SanitizerElementDictionary) -> Bool { false }
  func removeElement(_ element: SanitizerItem) -> Bool { false }
  func replaceElementWithChildren(_ element: SanitizerItem) -> Bool { false }
  func allowAttribute(_ attribute: SanitizerItem) -> Bool { false }
  func removeAttribute(_ attribute: SanitizerItem) -> Bool { false }
  func allowProcessingInstruction(_ target: String) -> Bool { false }
  func removeProcessingInstruction(_ target: String) -> Bool { false }

  func setComments(_ allow: Bool) -> Bool {
    guard allow, configuration.comments != true else { return false }
    configuration.comments = true
    return true
  }

  func setDataAttributes(_ allow: Bool) -> Bool { false }
  func setJavascriptURLs(_ allow: Bool) -> Bool { false }
  func removeUnsafe() -> Bool { false }
}

/// Selectors that never parse: these tests do not match anything.
private struct NoSelectors: SelectorParsing {
  func parseSelectorList(_ text: String) throws(DOMError) -> any ElementSelector {
    throw .syntax
  }
}

/// Computed style with no properties.
private struct NoComputedStyle: ComputedStyleReading {
  func propertyValue(
    _ property: String, of element: NodeID, pseudoElement: String?, in tree: DocumentTree
  ) -> String {
    ""
  }
}

@MainActor
@Suite struct HTMLSanitizingTests {
  @Test func aHostHasSanitizersOnlyWhenThePageGivesThem() {
    let without = DocumentHost(selectors: NoSelectors(), computedStyle: NoComputedStyle())
    let with = DocumentHost(
      selectors: NoSelectors(), computedStyle: NoComputedStyle(),
      sanitizing: CommentsOnlySanitizing())

    #expect(without.sanitizing == nil)
    #expect(with.sanitizing != nil)
  }

  @Test func anInvalidConfigurationMakesNoSanitizer() {
    let sanitizing = CommentsOnlySanitizing()
    let invalid = SanitizerDictionary(elements: [], removeElements: [])

    #expect(sanitizing.makeSanitizer(invalid, permissiveDefaults: true) == nil)
  }

  @Test func aConfigurationGivesTheParserItsSanitizerConfigurationWhenValid() throws {
    let sanitizing = CommentsOnlySanitizing()
    let comments = SanitizerDictionary(comments: true)

    let unsafe = try #require(sanitizing.parserConfiguration(comments, safe: false))
    let safe = try #require(sanitizing.parserConfiguration(comments, safe: true))
    let invalid = SanitizerDictionary(elements: [], removeElements: [])

    #expect(unsafe.allowsComments)
    #expect(!safe.allowsComments)
    #expect(sanitizing.parserConfiguration(invalid, safe: true) == nil)
  }

  @Test func aSanitizerSaysWhetherAMethodChangedItsConfiguration() throws {
    let sanitizing = CommentsOnlySanitizing()
    let sanitizer = try #require(
      sanitizing.makeSanitizer(sanitizing.builtInSafeDefault, permissiveDefaults: false))

    let changes = [sanitizer.setComments(true), sanitizer.setComments(true)]

    #expect(changes == [true, false])
    #expect(sanitizer.configuration.comments == true)
    #expect(sanitizer.configuration.elements == [SanitizerElementDictionary(name: .string("p"))])
  }
}
