import CSSParser
import StyleOutput

/// `text-overflow`: `[ clip | ellipsis | <string> ]{1,2}`
/// ([CSS Overflow 4, section 4.1](https://drafts.csswg.org/css-overflow-4/#text-overflow)),
/// without `fade` and `fade()`.
enum TextOverflowProperty {
  static let definition = PropertyDefinition.longhand(.textOverflow) { cursor in
    guard let first = mark(&cursor) else { return nil }
    if cursor.isAtEnd { return .textOverflow(.end(first)) }
    return mark(&cursor).map { .textOverflow(.sides(left: first, right: $0)) }
  }

  /// A value as CSS text.
  static func serialized(_ value: TextOverflow) -> String {
    switch value {
    case .end(let mark): serialized(mark)
    case .sides(let left, let right): "\(serialized(left)) \(serialized(right))"
    }
  }

  private static func mark(_ cursor: inout ValueCursor) -> TextOverflow.Mark? {
    if cursor.consumeKeyword("clip") { return .clip }
    if cursor.consumeKeyword("ellipsis") { return .ellipsis }
    guard case .string(let string) = cursor.consume()?.tokenKind else { return nil }
    return .string(string)
  }

  private static func serialized(_ mark: TextOverflow.Mark) -> String {
    switch mark {
    case .clip: "clip"
    case .ellipsis: "ellipsis"
    case .string(let string): CSSSerialization.string(string)
    }
  }
}
