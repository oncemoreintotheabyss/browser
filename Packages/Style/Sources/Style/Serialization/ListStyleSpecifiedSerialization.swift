import CSSParser
import Infra

/// `list-style`, already valid, as CSSOM writes its specified value: the position and the type
/// from their parts, a part left out at its initial value, and the shorthand back from them.
///
/// `list-style-image` is not supported, so the shorthand has only those two longhands, and a
/// `none` that is not the type's is the image's.
enum ListStyleSpecifiedSerialization {
  /// The longhands of `list-style`, in `DeclarationParser`'s order.
  static func longhandNames(of name: String) -> [String]? {
    name == "list-style" ? ["list-style-position", "list-style-type"] : nil
  }

  /// The position and the type; nil for another property or a part this cannot write.
  static func longhandValues(of name: String, _ components: [CSSComponentValue]) -> [String]? {
    guard name == "list-style" else { return nil }
    var position: String?
    var type: String?
    var hasNone = false
    for component in components {
      switch component.tokenKind {
      case .identifier(let word):
        let lowercased = word.asciiLowercased()
        if position == nil, lowercased == "inside" || lowercased == "outside" {
          position = lowercased
        } else if lowercased == "none" {
          hasNone = true
        } else {
          type =
            CounterStyle.isPredefined(lowercased) ? lowercased : CSSSerialization.identifier(word)
        }
      case .string(let text): type = CSSSerialization.string(text)
      default: return nil
      }
    }
    return [position ?? "outside", type ?? (hasNone ? "none" : "disc")]
  }

  /// The shorthand from the position and the type: those that are not initial, or `outside`
  /// when both are. A type named like a position needs the position before it to read back.
  static func shorthandValue(_ values: [String]) -> String {
    let isTypeAPosition = values[1] == "inside" || values[1] == "outside"
    let position = values[0] == "outside" && !isTypeAPosition ? nil : values[0]
    let parts = [position, values[1] == "disc" ? nil : values[1]].compactMap(\.self)
    return parts.isEmpty ? "outside" : parts.joined(separator: " ")
  }
}
