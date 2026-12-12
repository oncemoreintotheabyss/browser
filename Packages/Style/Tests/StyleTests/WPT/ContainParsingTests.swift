import DOM
import Foundation
import Style
import StyleOutput
import Testing

/// web-platform-tests' `css/css-contain/parsing` files for `contain`, run
/// from the pinned checkout under the ratchet. Their cases are the
/// top-level `test_computed_value`, `test_valid_value`, and
/// `test_invalid_value` calls, read with `MathScriptScanner`; each value is
/// set on `#target` of the file's own page as its `style` attribute, and:
///
/// - a computed case passes when the computed value serializes as the
///   expected value (the value itself when none is given);
/// - a valid case passes when the declaration is kept;
/// - an invalid case passes when the declaration is dropped.
struct ContainParsingTests {
  static let folder = "css/css-contain/parsing"

  static let files = ["contain-computed.html", "contain-invalid.html", "contain-valid.html"]

  @Test
  func containParsingFilesMatchExpectedFailures() throws {
    var results: [String: [(name: String, failed: Bool)]] = [:]
    for file in Self.files {
      let page = try MathTestPage(file: "\(Self.folder)/\(file)")
      let tokens = try TestScriptTokenizer.tokens(page.script)
      results["\(Self.folder)/\(file)"] = MathScriptScanner.topLevel(tokens).compactMap { item in
        guard case .call(let call) = item else { return nil }
        return page.containCase(call)
      }
    }
    try WPTRow.contain.report(results)
    try ConformanceRatchet.check(results)
  }
}

extension MathTestPage {
  /// A `contain` case, named as testharness names it, and whether it
  /// failed; nil for a call that is not one.
  func containCase(_ call: MathTestReader.Call) -> (name: String, failed: Bool)? {
    let strings = call.arguments.compactMap(\.string)
    guard strings.count >= 2, strings[0] == "contain" else { return nil }
    let value = strings[1]
    let declaration = "contain: \(value)"
    let isKept = !Stylesheet.declarations(ofStyleAttribute: declaration).isEmpty
    switch call.name {
    case "test_computed_value":
      let expected = strings.count > 2 ? strings[2] : value
      let actual = isKept ? computedContain(declaration) : nil
      return ("Property contain value '\(value)'", actual != expected)
    case "test_valid_value":
      return ("e.style['contain'] = \"\(value)\" should set the property value", !isKept)
    case "test_invalid_value":
      return ("e.style['contain'] = \"\(value)\" should not set the property value", isKept)
    default:
      return nil
    }
  }

  private func computedContain(_ declaration: String) -> String? {
    var styledDOM = dom
    styledDOM.setAttribute(Attribute(localName: "style", value: declaration), on: target)
    let styled = StyleResolver(
      stylesheets: stylesheets, environment: MediaEnvironment(width: 800, height: 600)
    ).style(styledDOM, document: document)
    return styled.style(of: target).map {
      ComputedValueSerialization.value(of: .contain, in: $0)
    }
  }
}
