import HTMLParser
import ScriptEngineInterface

/// Sanitizers that keep the dictionary they were given and record each method called on
/// them: enough to see what the bindings hand over. The page's own runs HTML's configuration
/// algorithms with WebSecurity. A configuration with both `elements` and `removeElements` is
/// the only one not valid.
@MainActor
final class RecordingSanitizing: HTMLSanitizing {
  private(set) var calls: [String] = []

  var builtInSafeDefault: SanitizerDictionary {
    SanitizerDictionary(
      elements: [SanitizerElementDictionary(name: .dictionary(name: "p", namespace: "html"))],
      comments: false)
  }

  func makeSanitizer(_ configuration: SanitizerDictionary, permissiveDefaults: Bool)
    -> (any ScriptSanitizer)?
  {
    guard configuration.elements == nil || configuration.removeElements == nil else { return nil }
    return RecordingSanitizer(configuration) { [unowned self] in self.calls.append($0) }
  }

  func parserConfiguration(_ configuration: SanitizerDictionary, safe: Bool)
    -> (any HTMLSanitizerConfiguration)?
  {
    guard configuration.elements == nil || configuration.removeElements == nil else { return nil }
    calls.append("parserConfiguration \(safe ? "safe" : "unsafe")")
    return ListParserConfiguration(configuration, safe: safe)
  }
}

/// A parser sanitizer configuration that reads only the `removeElements` and
/// `replaceWithChildrenElements` names of a dictionary, and when safe also removes `script`
/// and every `on` attribute, standing in for "remove unsafe".
struct ListParserConfiguration: HTMLSanitizerConfiguration {
  let removed: Set<String>
  let replaced: Set<String>
  let safe: Bool

  init(_ configuration: SanitizerDictionary, safe: Bool) {
    removed = Set((configuration.removeElements ?? []).map(Self.name))
    replaced = Set((configuration.replaceWithChildrenElements ?? []).map(Self.name))
    self.safe = safe
  }

  var allowsComments: Bool { true }

  func action(forElementNamed localName: String, namespace: HTMLNamespace) -> HTMLSanitizerAction {
    if replaced.contains(localName) { return .replaceWithChildren }
    return removed.contains(localName) || (safe && localName == "script") ? .remove : .keep
  }

  func allowsAttribute(
    _ attribute: HTMLTreeAttribute, onElementNamed localName: String, namespace: HTMLNamespace
  ) -> Bool {
    !(safe && attribute.localName.hasPrefix("on"))
  }

  func allowsProcessingInstruction(target: String) -> Bool { true }

  private static func name(_ item: SanitizerItem) -> String {
    switch item {
    case .string(let name): name
    case .dictionary(let name, _): name
    }
  }
}

/// A sanitizer that records each method called, with its argument, and says each changed it.
@MainActor
final class RecordingSanitizer: ScriptSanitizer {
  let configuration: SanitizerDictionary
  private let record: (String) -> Void

  init(_ configuration: SanitizerDictionary, record: @escaping (String) -> Void) {
    self.configuration = configuration
    self.record = record
  }

  func allowElement(_ element: SanitizerElementDictionary) -> Bool {
    let attributes = element.attributes.map { "+" + $0.map(Self.text).joined(separator: ",") }
    let removed = element.removeAttributes.map { "-" + $0.map(Self.text).joined(separator: ",") }
    return called("allowElement", Self.text(element.name) + (attributes ?? "") + (removed ?? ""))
  }

  func removeElement(_ element: SanitizerItem) -> Bool {
    called("removeElement", Self.text(element))
  }

  func replaceElementWithChildren(_ element: SanitizerItem) -> Bool {
    called("replaceElementWithChildren", Self.text(element))
  }

  func allowAttribute(_ attribute: SanitizerItem) -> Bool {
    called("allowAttribute", Self.text(attribute))
  }

  func removeAttribute(_ attribute: SanitizerItem) -> Bool {
    called("removeAttribute", Self.text(attribute))
  }

  func allowProcessingInstruction(_ target: String) -> Bool {
    called("allowProcessingInstruction", target)
  }

  func removeProcessingInstruction(_ target: String) -> Bool {
    called("removeProcessingInstruction", target)
  }

  func setComments(_ allow: Bool) -> Bool { called("setComments", String(allow)) }
  func setDataAttributes(_ allow: Bool) -> Bool { called("setDataAttributes", String(allow)) }
  func setJavascriptURLs(_ allow: Bool) -> Bool { called("setJavascriptURLs", String(allow)) }
  func removeUnsafe() -> Bool { called("removeUnsafe", "") }

  private func called(_ method: String, _ argument: String) -> Bool {
    record(method + " " + argument)
    return true
  }

  /// A name as `name`, or `name|namespace` for a dictionary, `name|` for a null namespace.
  private static func text(_ item: SanitizerItem) -> String {
    switch item {
    case .string(let name): name
    case .dictionary(let name, let namespace): name + "|" + (namespace ?? "")
    }
  }
}
