import Foundation
import HTMLParser
import JavaScriptCore
import ScriptEngineInterface

/// Native functions that make, change, and read `Sanitizer` configurations with the page's
/// ``HTMLSanitizing``, for the `Sanitizer` class.
///
/// A name crosses as a string, or as `[name, namespace]` for a dictionary; an element with
/// attributes as `[name, attributes, removeAttributes]`, each list null when it is not there;
/// a configuration as the array ``SanitizerValues`` reads.
///
/// https://html.spec.whatwg.org/#the-sanitizer-interface
extension DOMBindings {
  func installSanitizerFunctions() {
    define("hasSanitizing") { [unowned self] _ in .boolean(self.host.sanitizing != nil) }
    // `makeSanitizer(configuration)`: the sanitizer, held by the script, or null when the
    // configuration is not valid. A null configuration is the "default" preset.
    define("makeSanitizer") { [unowned self] arguments in
      guard let sanitizing = self.host.sanitizing else { return .object(nil) }
      let given = arguments.values.first.flatMap(SanitizerValues.dictionary)
      let sanitizer = sanitizing.makeSanitizer(
        given ?? sanitizing.builtInSafeDefault, permissiveDefaults: true)
      return .object(sanitizer.map(NativeSanitizer.init))
    }
    define("sanitizerConfiguration") { arguments in
      guard let sanitizer = arguments.sanitizer(0)?.sanitizer else { return .object(nil) }
      return .object(SanitizerValues.object(sanitizer.configuration))
    }
    // `parserSanitizer(configuration, safe)`: the parser sanitizer configuration, held by the
    // script, that a sanitizer's configuration, a converted dictionary, or null (the "default"
    // preset) gives; null when it is not valid.
    define("parserSanitizer") { [unowned self] arguments in
      guard let sanitizing = self.host.sanitizing, arguments.values.count > 1 else {
        return .object(nil)
      }
      let given = arguments.values[0]
      let dictionary =
        arguments.sanitizer(0)?.sanitizer.configuration
        ?? SanitizerValues.dictionary(given) ?? sanitizing.builtInSafeDefault
      let safe = arguments.values[1].toBool()
      let configuration = sanitizing.parserConfiguration(dictionary, safe: safe)
      return .object(configuration.map(NativeParserSanitizer.init))
    }
    // `sanitizerChange(sanitizer, method, argument)`: whether the method changed it.
    define("sanitizerChange") { arguments in
      guard let sanitizer = arguments.sanitizer(0)?.sanitizer, arguments.values.count > 2 else {
        return .boolean(false)
      }
      return .boolean(
        Self.change(sanitizer, method: arguments.string(1), argument: arguments.values[2]))
    }
  }

  private static func change(_ sanitizer: any ScriptSanitizer, method: String, argument: JSValue)
    -> Bool
  {
    let item = SanitizerValues.item(argument)
    let target = argument.toString() ?? ""
    switch method {
    case "allowElement":
      return sanitizer.allowElement(SanitizerValues.element(argument))
    case "removeElement": return sanitizer.removeElement(item)
    case "replaceElementWithChildren": return sanitizer.replaceElementWithChildren(item)
    case "allowAttribute": return sanitizer.allowAttribute(item)
    case "removeAttribute": return sanitizer.removeAttribute(item)
    case "allowProcessingInstruction": return sanitizer.allowProcessingInstruction(target)
    case "removeProcessingInstruction": return sanitizer.removeProcessingInstruction(target)
    case "setComments": return sanitizer.setComments(argument.toBool())
    case "setDataAttributes": return sanitizer.setDataAttributes(argument.toBool())
    case "setJavascriptURLs": return sanitizer.setJavascriptURLs(argument.toBool())
    case "removeUnsafe": return sanitizer.removeUnsafe()
    default: return false
    }
  }
}

/// A `Sanitizer`'s configuration as its script holds it: the wrapper keeps it alive for as
/// long as the `Sanitizer` is.
@MainActor
final class NativeSanitizer: NSObject {
  let sanitizer: any ScriptSanitizer

  init(_ sanitizer: any ScriptSanitizer) {
    self.sanitizer = sanitizer
  }
}

/// A parser sanitizer configuration as its script holds it, between reading the options and
/// parsing.
@MainActor
final class NativeParserSanitizer: NSObject {
  let configuration: any HTMLSanitizerConfiguration

  init(_ configuration: any HTMLSanitizerConfiguration) {
    self.configuration = configuration
  }
}

extension NativeArguments {
  func sanitizer(_ index: Int) -> NativeSanitizer? {
    guard index < values.count else { return nil }
    return values[index].toObject() as? NativeSanitizer
  }

  /// The parser sanitizer configuration at `index`, or nil when there is none.
  func parserSanitizer(_ index: Int) -> (any HTMLSanitizerConfiguration)? {
    guard index < values.count else { return nil }
    return (values[index].toObject() as? NativeParserSanitizer)?.configuration
  }
}
