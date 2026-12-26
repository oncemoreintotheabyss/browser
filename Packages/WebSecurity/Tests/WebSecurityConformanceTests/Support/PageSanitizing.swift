import HTMLParser
import ScriptEngineInterface
import WebSecurity

/// This package's Sanitizer configuration (`SanitizerConfig`) as a page run through
/// `WPTTestharness` hands it to the engine's `Sanitizer` class, through ScriptEngineInterface's
/// `HTMLSanitizing`: each dictionary converted to this package's input, and each configuration
/// back to a dictionary for `get()`.
@MainActor
final class PageSanitizing: HTMLSanitizing {
  var builtInSafeDefault: SanitizerDictionary {
    SanitizerDictionary(.builtInSafeDefault)
  }

  func makeSanitizer(_ configuration: SanitizerDictionary, permissiveDefaults: Bool)
    -> (any ScriptSanitizer)?
  {
    let input = SanitizerConfigInput(configuration)
    return SanitizerConfig(configuring: input, permissiveDefaults: permissiveDefaults)
      .map(PageSanitizer.init)
  }

  func parserConfiguration(_ configuration: SanitizerDictionary, safe: Bool)
    -> (any HTMLSanitizerConfiguration)?
  {
    let input = SanitizerConfigInput(configuration)
    return SanitizerConfig.forParsing(input, safe: safe).map(ParserSanitizerConfiguration.init)
  }
}

/// One `Sanitizer` object's configuration.
@MainActor
final class PageSanitizer: ScriptSanitizer {
  private var config: SanitizerConfig

  init(_ config: SanitizerConfig) {
    self.config = config
  }

  var configuration: SanitizerDictionary {
    SanitizerDictionary(SanitizerConfigInput(config.sortedForGet))
  }

  func allowElement(_ element: SanitizerElementDictionary) -> Bool {
    config.allowElement(SanitizerElementInput(element))
  }

  func removeElement(_ element: SanitizerItem) -> Bool {
    config.removeElement(SanitizerNameInput(element))
  }

  func replaceElementWithChildren(_ element: SanitizerItem) -> Bool {
    config.replaceElementWithChildren(SanitizerNameInput(element))
  }

  func allowAttribute(_ attribute: SanitizerItem) -> Bool {
    config.allowAttribute(SanitizerNameInput(attribute))
  }

  func removeAttribute(_ attribute: SanitizerItem) -> Bool {
    config.removeAttribute(SanitizerNameInput(attribute))
  }

  func allowProcessingInstruction(_ target: String) -> Bool {
    config.allowProcessingInstruction(target)
  }

  func removeProcessingInstruction(_ target: String) -> Bool {
    config.removeProcessingInstruction(target)
  }

  func setComments(_ allow: Bool) -> Bool { config.setComments(allow) }
  func setDataAttributes(_ allow: Bool) -> Bool { config.setDataAttributes(allow) }
  func setJavascriptURLs(_ allow: Bool) -> Bool { config.setJavascriptURLs(allow) }
  func removeUnsafe() -> Bool { config.removeUnsafe() }
}
