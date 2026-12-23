import CSSParser
import Infra
import StyleOutput

/// `counter-reset`, `counter-increment`, and `counter-set`: CSS Lists 3,
/// sections 4.1 and 4.2.
enum CounterProperties {
  static let counterReset = PropertyDefinition.longhand(.counterReset) { cursor in
    changes(&cursor, allowsReversed: true).map { .counterChanges($0) }
  }

  static let counterIncrement = PropertyDefinition.longhand(.counterIncrement) { cursor in
    changes(&cursor, allowsReversed: false).map { .counterChanges($0) }
  }

  static let counterSet = PropertyDefinition.longhand(.counterSet) { cursor in
    changes(&cursor, allowsReversed: false).map { .counterChanges($0) }
  }

  /// `[ <counter-name> <integer>? | <reversed-counter-name> <integer>? ]+ |
  /// none`, the reversed form only for `counter-reset`.
  static func changes(_ cursor: inout ValueCursor, allowsReversed: Bool) -> [CounterChange]? {
    if cursor.consumeKeyword("none") { return cursor.isAtEnd ? [] : nil }
    var changes: [CounterChange] = []
    while !cursor.isAtEnd {
      let name: String
      var isReversed = false
      switch cursor.consume() {
      case .token(let token):
        guard case .identifier(let identifier) = token.kind, let counter = counterName(identifier)
        else { return nil }
        name = counter
      case .function(let function)
      where allowsReversed && function.name.asciiLowercased() == "reversed":
        var arguments = ValueCursor(function.value)
        guard case .identifier(let identifier) = arguments.consume()?.tokenKind,
          arguments.isAtEnd, let counter = counterName(identifier)
        else { return nil }
        name = counter
        isReversed = true
      default:
        return nil
      }
      let value = cursor.attempt { $0.consumeInteger() }
      changes.append(CounterChange(name: name, value: value, isReversed: isReversed))
    }
    return changes.isEmpty ? nil : changes
  }

  /// `<counter-name>`: a `<custom-ident>` other than `none` (section 4),
  /// and so not a CSS-wide keyword or `default` (CSS Values 4, section
  /// 4.2). Names are case-sensitive.
  static func counterName(_ identifier: String) -> String? {
    let lowercased = identifier.asciiLowercased()
    guard lowercased != "none", lowercased != "default", CSSWideKeyword(rawValue: lowercased) == nil
    else { return nil }
    return identifier
  }
}
