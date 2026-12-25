/// HTML sanitization's configuration, as an engine's `Sanitizer` class needs it: a new
/// `Sanitizer` is configured from a dictionary a script gave, or from the "default" preset, and
/// then changed by its methods and read back by `get()`.
///
/// The page supplies it, so that neither this seam nor a script engine depends on the
/// configuration's algorithms; the engine converts the script's dictionaries per Web IDL and
/// keeps the ``ScriptSanitizer`` the page makes.
///
/// https://html.spec.whatwg.org/#the-sanitizer-interface
@MainActor
public protocol HTMLSanitizing: AnyObject {
  /// The built-in safe default configuration, which the "default" preset names.
  ///
  /// https://html.spec.whatwg.org/#built-in-safe-default-configuration
  var builtInSafeDefault: SanitizerDictionary { get }

  /// "Configure" a new `Sanitizer` from `configuration`, with `permissiveDefaults`: nil when
  /// the result is not valid, where the constructor throws a `TypeError`.
  ///
  /// https://html.spec.whatwg.org/#configure-a-sanitizer
  func makeSanitizer(_ configuration: SanitizerDictionary, permissiveDefaults: Bool)
    -> (any ScriptSanitizer)?
}
