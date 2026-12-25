import CSSParser
import Infra

/// A `box-shadow` or `text-shadow` value, already valid, as CSSOM writes its specified value:
/// each shadow's color first, then its lengths as written, then `inset`, as browsers write
/// them; `none` alone.
enum ShadowSpecifiedSerialization {
  /// The shadows of `components`, the value without white space, or nil when a part has no
  /// serialization here.
  static func value(of components: [CSSComponentValue]) -> String? {
    if components.count == 1, case .identifier(let keyword) = components[0].tokenKind {
      return keyword.asciiLowercased() == "none" ? "none" : nil
    }
    var shadows: [String] = []
    for shadow in components.split(whereSeparator: { $0.tokenKind == .comma }) {
      guard let text = self.shadow(shadow) else { return nil }
      shadows.append(text)
    }
    return shadows.joined(separator: ", ")
  }

  private static func shadow(_ components: ArraySlice<CSSComponentValue>) -> String? {
    var color: String?
    var lengths: [String] = []
    var isInset = false
    for component in components {
      if case .identifier(let keyword) = component.tokenKind, keyword.asciiLowercased() == "inset" {
        isInset = true
      } else if SpecifiedComponent.isLength(component) {
        guard let length = SpecifiedComponent.length(component) else { return nil }
        lengths.append(length)
      } else {
        guard let written = SpecifiedComponent.color(component) else { return nil }
        color = written
      }
    }
    let parts = [color].compactMap(\.self) + lengths + (isInset ? ["inset"] : [])
    return parts.joined(separator: " ")
  }
}
