import CSSParser
import Infra
import StyleOutput

/// `overflow-clip-margin` and its longhands, as CSS text: `padding-box` is
/// left out, and a length of zero beside another box.
enum OverflowClipMarginSerialization {
  /// The computed value on one side.
  static func value(_ margin: OverflowClipMargin) -> String {
    text(
      box: margin.box.rawValue, offset: ComputedValueSerialization.pixels(margin.offset))
  }

  /// The longhands of a shorthand, or nil for any other name.
  static func longhandNames(of name: String) -> [String]? {
    switch name {
    case "overflow-clip-margin":
      ["top", "right", "bottom", "left"].map { "\(name)-\($0)" }
    case "overflow-clip-margin-block", "overflow-clip-margin-inline":
      ["start", "end"].map { "\(name)-\($0)" }
    default: nil
    }
  }

  /// The specified value of each longhand a declaration of `name` sets, or
  /// nil for the name of any other property.
  static func longhandValues(of name: String, _ components: [CSSComponentValue]) -> [String]? {
    guard name.hasPrefix("overflow-clip-margin") else { return nil }
    var box = BackgroundBox.paddingBox.rawValue
    var offset = "0px"
    for component in components {
      if case .identifier(let keyword) = component.tokenKind {
        box = keyword.asciiLowercased()
      } else if let length = SpecifiedComponent.length(component) {
        offset = length
      } else {
        return nil
      }
    }
    let count = longhandNames(of: name)?.count ?? 1
    return Array(repeating: text(box: box, offset: offset), count: count)
  }

  /// A shorthand from the values of its longhands. It takes one value, so it
  /// cannot say that two sides differ: then it is empty.
  static func shorthandValue(_ values: [String]) -> String {
    values.allSatisfy { $0 == values[0] } ? values[0] : ""
  }

  private static func text(box: String, offset: String) -> String {
    if box == BackgroundBox.paddingBox.rawValue { return offset }
    return offset == "0px" ? box : "\(box) \(offset)"
  }
}
