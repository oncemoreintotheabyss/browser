import Foundation

/// Reads `serialize-testcommon.js`'s `test_computed_serialization(property, value, expected)`
/// and `test_used_serialization(...)` calls, written out or inside a file's wrapper, for
/// `MathTestReader`.
///
/// A call is read only when its expected value is a plain number, percentage, or dimension:
/// such a value serializes one way, so a value that resolves to the same thing checks what
/// the file checks. An expected `calc()` tests how the expression is written back, which
/// needs the value's own serialization, so it is not read; nor is a call for a property whose
/// values `MathTestPage` cannot carry.
enum SerializationCallReader {
  static let helpers: Set<String> = ["test_computed_serialization", "test_used_serialization"]

  struct Read: Equatable {
    var value: String
    var expected: String
    var type: MathTestReader.ValueType
  }

  /// The call's value, expected value, and type. `bindings` gives the arguments of the
  /// wrapper call by the wrapper's parameter names, and `options` its options object.
  static func read(
    _ call: MathTestReader.Call, bindings: [String: MathTestReader.Argument] = [:],
    options: [String: String] = [:]
  ) -> Read? {
    guard helpers.contains(call.name), call.arguments.count == 3 else { return nil }
    guard let property = resolved(call.arguments[0], bindings, options: options),
      let type = types[property],
      let value = resolved(call.arguments[1], bindings),
      let expected = resolved(call.arguments[2], bindings),
      isPlain(expected)
    else { return nil }
    return Read(value: value, expected: expected, type: type)
  }

  /// An argument's text: a string, a parameter the wrapper call gave a string, or for
  /// `prop || 'fallback'`, the call's `prop` option or the fallback.
  private static func resolved(
    _ argument: MathTestReader.Argument, _ bindings: [String: MathTestReader.Argument],
    options: [String: String] = [:]
  ) -> String? {
    switch argument {
    case .string(let text): return text
    case .other(let name): return bindings[name]?.string
    case .orDefault(let name, let fallback): return options[name] ?? fallback
    case .options: return nil
    }
  }

  /// A number, percentage, or dimension, with no function around it.
  static func isPlain(_ value: String) -> Bool {
    value.wholeMatch(of: /-?(\d+\.?\d*|\.\d+)(e[+-]?\d+)?([a-z]+|%)?/) != nil
  }

  /// The properties the files test, by the type `MathTestPage` checks their values as.
  private static let types: [String: MathTestReader.ValueType] = [
    "letter-spacing": .length,
    "margin-left": .length,
    "text-indent": .length,
    "transition-delay": .time,
    "width": .length,
  ]
}
