import CSSParser
import Infra

/// `background-image` values, already valid, as CSSOM writes their specified values, one layer
/// after another, as browsers write them: `none`, a URL as `url()` of a string, a gradient as
/// `GradientSpecifiedSerialization` writes it, and `cross-fade()` with each image before its
/// percentage.
enum BackgroundImageSpecifiedSerialization {
  /// The value, or nil when a layer has no serialization here (`image()`, `image-set()`,
  /// `light-dark()`), for the caller to keep the text as written.
  static func value(of components: [CSSComponentValue]) -> String? {
    var layers: [String] = []
    for layer in components.split(whereSeparator: { $0.tokenKind == .comma }) {
      guard layer.count == 1, let image = image(layer[layer.startIndex]) else { return nil }
      layers.append(image)
    }
    return layers.isEmpty ? nil : layers.joined(separator: ", ")
  }

  private static func image(_ component: CSSComponentValue) -> String? {
    switch component.tokenKind {
    case .url(let url): return "url(" + CSSSerialization.string(url) + ")"
    case .identifier(let name) where name.asciiLowercased() == "none": return "none"
    default: break
    }
    guard case .function(let function) = component else { return nil }
    switch function.name.asciiLowercased() {
    case "cross-fade": return crossFade(function)
    case "url":
      let arguments = function.value.filter { !$0.isWhitespace }
      guard arguments.count == 1, case .string(let url) = arguments[0].tokenKind else {
        return nil
      }
      return "url(" + CSSSerialization.string(url) + ")"
    default: return GradientSpecifiedSerialization.gradient(function)
    }
  }

  /// `cross-fade()`: each argument's image or color, then its percentage when it has one.
  private static func crossFade(_ function: CSSFunction) -> String? {
    var arguments: [String] = []
    let components = function.value.filter { !$0.isWhitespace }
    for argument in components.split(whereSeparator: { $0.tokenKind == .comma }) {
      var image: String?
      var percentage: String?
      for component in argument {
        if case .percentage(let value) = component.tokenKind {
          percentage = SpecifiedValueSerialization.number(value.value) + "%"
        } else {
          image = self.image(component) ?? SpecifiedComponent.color(component)
        }
      }
      guard let image else { return nil }
      arguments.append([image, percentage].compactMap(\.self).joined(separator: " "))
    }
    return "cross-fade(" + arguments.joined(separator: ", ") + ")"
  }
}
