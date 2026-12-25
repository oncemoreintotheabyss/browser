import CSSParser
import Infra

/// A `counter-reset`, `counter-increment`, or `counter-set` value, already valid, as CSSOM
/// writes its specified value: each counter's name, and its value, the default one (0, or 1 for
/// `counter-increment`) when it is left out, as browsers write them; a reversed counter left
/// without a value keeps none, since its default is known only when computed.
enum CounterSpecifiedSerialization {
  /// The counters of `components`, the value without white space, or nil when a value has no
  /// serialization here.
  static func value(of components: [CSSComponentValue], defaultValue: Int) -> String? {
    if components.count == 1, case .identifier(let keyword) = components[0].tokenKind,
      keyword.asciiLowercased() == "none"
    {
      return "none"
    }
    var parts: [String] = []
    var index = 0
    while index < components.count {
      guard let name = counterName(components[index]) else { return nil }
      parts.append(name.text)
      index += 1
      if index < components.count, counterName(components[index]) == nil {
        guard let value = integer(components[index]) else { return nil }
        parts.append(value)
        index += 1
      } else if !name.isReversed {
        parts.append(String(defaultValue))
      }
    }
    return parts.joined(separator: " ")
  }

  private static func counterName(_ component: CSSComponentValue) -> (
    text: String, isReversed: Bool
  )? {
    if case .identifier(let name) = component.tokenKind {
      return (CSSSerialization.identifier(name), false)
    }
    guard case .function(let function) = component, function.name.asciiLowercased() == "reversed",
      case .identifier(let name)? = function.value.first(where: { !$0.isWhitespace })?.tokenKind
    else { return nil }
    return ("reversed(\(CSSSerialization.identifier(name)))", true)
  }

  private static func integer(_ component: CSSComponentValue) -> String? {
    if case .function = component { return MathFunctionSerialization.specifiedValue(of: component) }
    guard case .number(let number) = component.tokenKind else { return nil }
    return SpecifiedValueSerialization.number(number.value)
  }
}
