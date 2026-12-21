import DOM
import DocumentParser
import Foundation
import Style
import StyleOutput
import Testing

/// web-platform-tests' math function files of `css/css-values`, run from
/// the pinned checkout under the ratchet. `MathTestReader` reads each
/// file's cases; each is checked through the cascade on the file's own
/// page, with the case's declaration as `#target`'s `style` attribute:
///
/// - A `<length>` is `margin-left` itself, resolved against the width of
///   the nearest ancestor with a width in pixels (784, the body's, when
///   there is none), as layout would.
/// - A `<number>` is `margin-left: calc((value) * 1px)`; an `<angle>`,
///   `<time>`, and the other dimensions are divided by their canonical
///   unit first. An `<integer>` is `z-index`.
/// - Two values are equivalent when they are equal to six significant
///   digits, which is what a browser serializes, or within the case's
///   `approx`.
/// - A value is invalid when the declaration is dropped.
struct MathFunctionTests {
  static let folder = "css/css-values"

  static let files = [
    "acos-asin-atan-atan2-computed.html", "acos-asin-atan-atan2-invalid.html",
    "calc-complex-unresolved-serialize.html",
    "calc-infinity-nan-computed.html", "calc-invalid-parsing.html",
    "clamp-integer-computed.html", "clamp-integer-invalid.html", "clamp-length-computed.html",
    "clamp-length-invalid.html", "exp-log-compute.html", "exp-log-invalid.html",
    "exp-log-serialize.html",
    "hypot-pow-sqrt-computed.html", "hypot-pow-sqrt-invalid.html", "hypot-pow-sqrt-serialize.html",
    "max-unitless-zero-invalid.html",
    "minmax-angle-computed.html", "minmax-angle-invalid.html", "minmax-angle-serialize.html",
    "minmax-integer-computed.html",
    "minmax-length-computed.html", "minmax-length-invalid.html", "minmax-length-serialize.html",
    "minmax-length-percent-computed.html", "minmax-length-percent-invalid.html",
    "minmax-length-percent-serialize.html",
    "minmax-number-computed.html", "minmax-number-invalid.html", "minmax-number-serialize.html",
    "minmax-percentage-computed.html", "minmax-percentage-invalid.html",
    "minmax-percentage-serialize.html",
    "minmax-time-computed.html", "minmax-time-invalid.html", "minmax-time-serialize.html",
    "progress-serialize.html",
    "round-mod-rem-computed.html", "round-mod-rem-invalid.html", "round-mod-rem-serialize.html",
    "signs-abs-computed.html", "signs-abs-invalid.html", "signs-abs-serialize.html",
    "sin-cos-tan-computed.html", "sin-cos-tan-invalid.html",
  ]

  @Test
  func mathFunctionFilesMatchExpectedFailures() throws {
    var results: [String: [(name: String, failed: Bool)]] = [:]
    var total = 0
    var passing = 0
    for file in Self.files {
      let page = try MathTestPage(file: "\(Self.folder)/\(file)")
      let cases = try MathTestReader.cases(in: page.script).map { testCase in
        (name: testCase.name, failed: !page.passes(testCase.check))
      }
      total += cases.count
      passing += cases.count { !$0.failed }
      results["\(Self.folder)/\(file)"] = cases
    }
    print("wpt/\(Self.folder) math functions: \(passing) / \(total) passing")
    try WPTRow.values.check(results)
  }
}

/// One file's page, styled once per declaration.
struct MathTestPage {
  var dom: DOMTree
  var document: NodeID
  var target: NodeID
  var script: String
  var stylesheets: [Stylesheet]

  init(file: String) throws {
    let url = ConformanceRatchet.suite.appending(path: file)
    var page = DocumentTree()
    let root = page.parseDocument(try String(contentsOf: url, encoding: .utf8))
    let tree = page.dom
    script = tree.descendants(of: root)
      .filter { tree.localName(of: $0) == "script" }
      .compactMap { tree.textContent(of: $0) }
      .joined(separator: "\n")
    // Files of `parsing-testcommon.js` have no `#target`; the root element
    // stands in.
    let rootElement = tree.descendants(of: root).first { tree.localName(of: $0) == "html" }
    target = tree.element(withID: "target", in: root) ?? rootElement ?? root
    stylesheets =
      [Stylesheet.userAgentHTML]
      + DocumentStylesheets.authorStylesheets(in: tree, document: root)
    dom = tree
    document = root
  }

  func passes(_ check: MathTestReader.Check) -> Bool {
    switch check {
    case .equivalent(let value, let expected, let type, let approximately):
      guard let actual = resolve(value, as: type), let wanted = resolve(expected, as: type) else {
        return false
      }
      if let approximately { return Swift.abs(actual - wanted) <= approximately }
      return Self.significant(actual) == Self.significant(wanted)
    case .invalid(let value, let property):
      return Stylesheet.declarations(ofStyleAttribute: "\(property): \(value)").isEmpty
    case .invalidAs(let value, let type):
      return Stylesheet.declarations(ofStyleAttribute: Self.declaration(value, as: type)).isEmpty
    case .beyond(let value, let type, let isPositive):
      guard let actual = resolve(value, as: type) else { return false }
      return isPositive ? actual >= 1e6 : actual <= -1e6
    }
  }

  /// The declaration that carries a value of `type`.
  static func declaration(_ value: String, as type: MathTestReader.ValueType) -> String {
    switch type {
    case .angle: "margin-left: calc((\(value)) / 1deg * 1px)"
    case .flex: "margin-left: calc((\(value)) / 1fr * 1px)"
    case .frequency: "margin-left: calc((\(value)) / 1hz * 1px)"
    case .integer: "position: absolute; z-index: \(value)"
    case .length: "margin-left: \(value)"
    case .number: "margin-left: calc((\(value)) * 1px)"
    case .resolution: "margin-left: calc((\(value)) / 1dppx * 1px)"
    case .time: "margin-left: calc((\(value)) / 1s * 1px)"
    }
  }

  /// The value's used value, or nil when it is invalid.
  func resolve(_ value: String, as type: MathTestReader.ValueType) -> Double? {
    let text = Self.declaration(value, as: type)
    guard Stylesheet.declarations(ofStyleAttribute: text).count == (type == .integer ? 2 : 1)
    else { return nil }
    var styledDOM = dom
    styledDOM.setAttribute(Attribute(localName: "style", value: text), on: target)
    let styled = StyleResolver(
      stylesheets: stylesheets, environment: MediaEnvironment(width: 800, height: 600)
    ).style(styledDOM, document: document)
    guard let style = styled.style(of: target) else { return nil }
    if type == .integer {
      guard case .integer(let level) = style.zIndex else { return nil }
      return Double(level)
    }
    return style.marginLeft.lengthPercentage?.resolved(against: containingWidth(in: styled))
  }

  /// The width of the nearest ancestor of the target with one in pixels.
  private func containingWidth(in styled: StyledDocument) -> Double {
    var node = dom.parent(of: target)
    while let ancestor = node {
      if case .length(let pixels)? = styled.style(of: ancestor)?.width.lengthPercentage {
        return pixels
      }
      node = dom.parent(of: ancestor)
    }
    return 784
  }

  /// The value to six significant digits.
  static func significant(_ value: Double) -> String {
    let text = String(format: "%.6g", value)
    return text == "-0" ? "0" : text
  }
}
