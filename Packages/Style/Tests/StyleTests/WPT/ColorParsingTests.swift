import DOM
import Foundation
import Style
import StyleOutput
import Testing

/// web-platform-tests' `css/css-color/parsing` files for `<color>`, run
/// from the pinned checkout under the ratchet. `ColorTestReader` reads each
/// file's cases; each value is set on `#target` of the file's own page as
/// its `style` attribute, and:
///
/// - a computed case passes when the value and the expected value compute
///   to the same sRGB color, within 0.006 per component (about 1.5 in
///   255): `StyleOutput` holds every color as gamut-mapped sRGB, so an
///   expected `lab(...)` is compared by what it maps to;
/// - a valid case passes when the declaration is kept (and, given an
///   expected serialization, computes like it);
/// - an invalid case passes when the declaration is dropped.
///
/// Only the color properties `StyleOutput` has are checked.
struct ColorParsingTests {
  static let folder = "css/css-color/parsing"

  static let files = [
    "alpha-color-computed.html",
    "alpha-color-parsing-invalid.html",
    "alpha-color-parsing-valid.html",
    "color-computed-color-function.html",
    "color-computed-color-mix-function.html",
    "color-computed-contrast-color-function.html",
    "color-computed-hex-color.html",
    "color-computed-hsl.html",
    "color-computed-hwb.html",
    "color-computed-lab.html",
    "color-computed-named-color.html",
    "color-computed-none.html",
    "color-computed-powerless.html",
    "color-computed-relative-color.html",
    "color-computed-rgb.html",
    "color-computed.html",
    "color-invalid-color-function.html",
    "color-invalid-color-layers-function.html",
    "color-invalid-color-mix-function.html",
    "color-invalid-contrast-color-function.html",
    "color-invalid-hex-color.html",
    "color-invalid-hsl.html",
    "color-invalid-hwb.html",
    "color-invalid-lab.html",
    "color-invalid-named-color.html",
    "color-invalid-relative-color.html",
    "color-invalid-rgb.html",
    "color-invalid.html",
    "color-mix-out-of-gamut.html",
    "color-valid-color-function.html",
    "color-valid-color-layers-function.html",
    "color-valid-color-mix-function.html",
    "color-valid-contrast-color-function.html",
    "color-valid-hsl.html",
    "color-valid-hwb.html",
    "color-valid-lab.html",
    "color-valid-relative-color-opaque-alpha.html",
    "color-valid-relative-color.html",
    "color-valid-rgb.html",
    "color-valid-system-color.html",
    "color-valid.html",
    "opacity-auto-computed.tentative.html",
    "opacity-auto-valid.tentative.html",
    "opacity-computed.html",
    "opacity-invalid.html",
    "opacity-valid.html",
    "relative-color-out-of-gamut.html",
  ]

  static let properties: [String: StyleProperty] = [
    "background-color": .backgroundColor, "border-bottom-color": .borderBottomColor,
    "border-left-color": .borderLeftColor, "border-right-color": .borderRightColor,
    "border-top-color": .borderTopColor, "color": .color,
  ]

  /// The other properties of the folder's files, checked by their computed
  /// values as `ComputedValueSerialization` writes them.
  static let serializedProperties: [String: StyleProperty] = [
    "opacity": .opacity
  ]

  @Test
  func colorParsingFilesMatchExpectedFailures() throws {
    var results: [String: [(name: String, failed: Bool)]] = [:]
    var total = 0
    var passing = 0
    for file in Self.files {
      let page = try MathTestPage(file: "\(Self.folder)/\(file)")
      let cases = try ColorTestReader.cases(in: page.script).compactMap { testCase in
        page.passes(testCase.check).map { (name: testCase.name, failed: !$0) }
      }
      total += cases.count
      passing += cases.count { !$0.failed }
      results["\(Self.folder)/\(file)"] = cases
    }
    print("wpt/\(Self.folder): \(passing) / \(total) passing")
    try WPTRow.color.check(results)
  }
}

extension MathTestPage {
  /// Whether the case passes; nil when its property is not one `Style`
  /// has.
  func passes(_ check: ColorTestReader.Check) -> Bool? {
    if let passes = passesAsSerialized(check) { return passes }
    switch check {
    case .computed(let property, let value, let expected),
      .valid(let property, let value, let expected):
      guard let styleProperty = ColorParsingTests.properties[property] else { return nil }
      guard let actual = color(value, property: property, styleProperty) else { return false }
      guard let expected else { return true }
      guard let wanted = color(expected, property: property, styleProperty) else { return false }
      return Self.isClose(actual, wanted)
    case .computedOver(let currentColor, let property, let value, let expected):
      guard let styleProperty = ColorParsingTests.properties[property] else { return nil }
      let over = "color: \(currentColor); "
      guard let actual = color(value, property: property, styleProperty, prefix: over),
        let wanted = color(expected, property: property, styleProperty, prefix: over)
      else { return false }
      return Self.isClose(actual, wanted)
    case .invalid(let property, let value):
      guard ColorParsingTests.properties[property] != nil else { return nil }
      return Stylesheet.declarations(ofStyleAttribute: "\(property): \(value)").isEmpty
    }
  }

  /// Whether a case of a property that is not a color passes, nil for a
  /// property not in `ColorParsingTests.serializedProperties`: a computed
  /// case when `ComputedValueSerialization` writes the expected value, a
  /// valid one when the declaration is kept and computes like the expected
  /// value, and an invalid one when it is dropped.
  func passesAsSerialized(_ check: ColorTestReader.Check) -> Bool? {
    switch check {
    case .computed(let property, let value, let expected):
      guard let styleProperty = ColorParsingTests.serializedProperties[property] else {
        return nil
      }
      return serialized(value, property: property, styleProperty) == (expected ?? value)
    case .valid(let property, let value, let expected):
      guard let styleProperty = ColorParsingTests.serializedProperties[property] else {
        return nil
      }
      guard let actual = serialized(value, property: property, styleProperty) else {
        return false
      }
      guard let expected else { return true }
      return actual == serialized(expected, property: property, styleProperty)
    case .invalid(let property, let value):
      guard ColorParsingTests.serializedProperties[property] != nil else { return nil }
      return Stylesheet.declarations(ofStyleAttribute: "\(property): \(value)").isEmpty
    case .computedOver:
      return nil
    }
  }

  /// `property`'s computed value with `value`, as `getComputedStyle()`
  /// serializes it, or nil when the declaration is dropped.
  func serialized(_ value: String, property: String, _ styleProperty: StyleProperty) -> String? {
    let text = "\(property): \(value)"
    guard Stylesheet.declarations(ofStyleAttribute: text).count == 1 else { return nil }
    var styledDOM = dom
    styledDOM.setAttribute(Attribute(localName: "style", value: text), on: target)
    let styled = StyleResolver(
      stylesheets: stylesheets, environment: MediaEnvironment(width: 800, height: 600)
    ).style(styledDOM, document: document)
    return styled.style(of: target).map {
      ComputedValueSerialization.value(of: styleProperty, in: $0)
    }
  }

  /// The computed color of `property` with `value`, or nil when the
  /// declaration is dropped. `prefix`, declarations of the same `style`
  /// attribute before it, sets the target's `color`.
  func color(
    _ value: String, property: String, _ styleProperty: StyleProperty, prefix: String = ""
  ) -> AbsoluteColor? {
    let text = "\(property): \(value)"
    guard Stylesheet.declarations(ofStyleAttribute: text).count == 1 else { return nil }
    var styledDOM = dom
    styledDOM.setAttribute(Attribute(localName: "style", value: prefix + text), on: target)
    let styled = StyleResolver(
      stylesheets: stylesheets, environment: MediaEnvironment(width: 800, height: 600)
    ).style(styledDOM, document: document)
    guard let style = styled.style(of: target) else { return nil }
    let color: StyleColor
    switch styleProperty {
    case .backgroundColor: color = style.backgroundColor
    case .borderBottomColor: color = style.borderBottomColor
    case .borderLeftColor: color = style.borderLeftColor
    case .borderRightColor: color = style.borderRightColor
    case .borderTopColor: color = style.borderTopColor
    default: color = .absolute(style.color)
    }
    return color.resolved(currentColor: style.color)
  }

  static func isClose(_ first: AbsoluteColor, _ second: AbsoluteColor) -> Bool {
    let differences = [
      first.red - second.red, first.green - second.green, first.blue - second.blue,
      first.alpha - second.alpha,
    ]
    return differences.allSatisfy { abs($0) <= 0.006 }
  }
}
