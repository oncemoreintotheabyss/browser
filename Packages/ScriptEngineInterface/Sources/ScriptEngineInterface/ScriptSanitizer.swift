/// A `Sanitizer` object's configuration, as the page keeps it for the engine: each method is
/// the `Sanitizer` method of its name, returning whether it changed the configuration.
///
/// https://html.spec.whatwg.org/#the-sanitizer-interface
@MainActor
public protocol ScriptSanitizer: AnyObject {
  /// The configuration as `get()` returns it, its lists sorted.
  ///
  /// https://html.spec.whatwg.org/#dom-sanitizer-get
  var configuration: SanitizerDictionary { get }

  func allowElement(_ element: SanitizerElementDictionary) -> Bool
  func removeElement(_ element: SanitizerItem) -> Bool
  func replaceElementWithChildren(_ element: SanitizerItem) -> Bool
  func allowAttribute(_ attribute: SanitizerItem) -> Bool
  func removeAttribute(_ attribute: SanitizerItem) -> Bool
  /// `allowProcessingInstruction()`, given the instruction's target.
  func allowProcessingInstruction(_ target: String) -> Bool
  /// `removeProcessingInstruction()`, given the instruction's target.
  func removeProcessingInstruction(_ target: String) -> Bool
  func setComments(_ allow: Bool) -> Bool
  func setDataAttributes(_ allow: Bool) -> Bool
  func setJavascriptURLs(_ allow: Bool) -> Bool
  func removeUnsafe() -> Bool
}
