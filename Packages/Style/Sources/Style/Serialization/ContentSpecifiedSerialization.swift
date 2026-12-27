import CSSParser
import Infra

/// A `content` value, already valid, as CSSOM writes its specified value: its items in order,
/// keywords in lowercase, and a counter's style matched as CSS Counter Styles 3, section 2.1,
/// says (a predefined name in lowercase) and left out when it is `decimal`, the default.
enum ContentSpecifiedSerialization {
  private static let keywords: Set = [
    "close-quote", "no-close-quote", "no-open-quote", "none", "normal", "open-quote",
  ]

  /// The value of `components`, without white space, or nil when an item has no serialization
  /// here.
  static func value(of components: [CSSComponentValue]) -> String? {
    var parts: [String] = []
    for component in components {
      guard let part = item(component) else { return nil }
      parts.append(part)
    }
    return parts.joined(separator: " ")
  }

  private static func item(_ component: CSSComponentValue) -> String? {
    if case .function(let function) = component {
      return counter(function)
    }
    switch component.tokenKind {
    case .delimiter("/"): return "/"
    case .identifier(let name):
      let lowercased = name.asciiLowercased()
      return keywords.contains(lowercased) ? lowercased : nil
    case .string(let text): return CSSSerialization.string(text)
    default: return nil
    }
  }

  /// `counter( <counter-name>, <counter-style>? )` or `counters( <counter-name>, <string>,
  /// <counter-style>? )`, with a named counter style.
  private static func counter(_ function: CSSFunction) -> String? {
    let functionName = function.name.asciiLowercased()
    guard functionName == "counter" || functionName == "counters" else { return nil }
    var arguments = function.value.filter { !$0.isWhitespace && $0.tokenKind != .comma }[...]
    guard case .identifier(let name)? = arguments.popFirst()?.tokenKind else { return nil }
    var parts = [CSSSerialization.identifier(name)]
    if functionName == "counters" {
      guard case .string(let separator)? = arguments.popFirst()?.tokenKind else { return nil }
      parts.append(CSSSerialization.string(separator))
    }
    if let argument = arguments.popFirst() {
      guard case .identifier(let style) = argument.tokenKind else { return nil }
      if let written = counterStyle(style) { parts.append(written) }
    }
    guard arguments.isEmpty else { return nil }
    return "\(functionName)(\(parts.joined(separator: ", ")))"
  }

  /// A counter style's name as written, nil for `decimal`, the default.
  private static func counterStyle(_ name: String) -> String? {
    let lowercased = name.asciiLowercased()
    guard CounterStyle.isPredefined(lowercased) || lowercased == "none" else {
      return CSSSerialization.identifier(name)
    }
    return lowercased == "decimal" ? nil : lowercased
  }
}
