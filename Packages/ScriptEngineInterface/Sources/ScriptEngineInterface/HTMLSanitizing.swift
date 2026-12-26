import HTMLParser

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

  /// The parser sanitizer configuration `configuration` gives `setHTML()`, `parseHTML()`,
  /// and their unsafe counterparts: "get a sanitizer config from options" once the engine has
  /// read the options into a dictionary (a `Sanitizer`'s configuration, the "default" preset's,
  /// or the script's own), configured with permissive defaults unless `safe`, and with
  /// "remove unsafe" applied when `safe`. Nil when the result is not valid, where the method
  /// throws a `TypeError`.
  ///
  /// https://html.spec.whatwg.org/#get-a-sanitizer-config-from-options
  func parserConfiguration(_ configuration: SanitizerDictionary, safe: Bool)
    -> (any HTMLSanitizerConfiguration)?
}
