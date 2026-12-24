import Foundation
import JavaScriptCore
import WebURL

/// A `content-security-policy/embedded-enforcement/` page's `tests` array, read by running its
/// inline scripts in JavaScriptCore after `support/testharness-helper.sub.js`, with the
/// harness's `async_test` and `subsetTest` doing nothing and the helper's origins written out as
/// wptserve serves them. Each test is its members: strings, booleans (`IframeLoad`), or null.
struct EmbeddedEnforcementPage {
  enum ReadError: Error {
    case script(String)
  }

  static let directory = "content-security-policy/embedded-enforcement"
  static let sameOrigin = WebURL("http://web-platform.test:8000/")!
  static let crossOrigin = WebURL("http://天気の良い日.web-platform.test:8000/")!
  /// The `https` variant on the `http` port, which `'self'` matches.
  static let secureCrossOrigin = WebURL("https://天気の良い日.web-platform.test:8000/")!

  var tests: [[String: Any]]

  init(path: String) throws {
    let page = try String(contentsOf: Suite.url("wpt/\(path)"), encoding: .utf8)
    let helper = try String(
      contentsOf: Suite.url("wpt/\(Self.directory)/support/testharness-helper.sub.js"),
      encoding: .utf8)
    let stubs = """
      var async_test = function() {}; var subsetTest = function() {};
      getOrigin = function() { return "\(Self.sameOrigin.origin.serialized)"; };
      getCrossOrigin = function() { return "\(Self.crossOrigin.serialized)"; };
      getSecureCrossOrigin = function() { return "\(Self.secureCrossOrigin.serialized)"; };
      """
    let scripts = [helper, stubs] + GeneratedPageMarkup(markup: page).inlineScripts
    let json = try Self.run(scripts)
    let data = Data(json.utf8)
    tests =
      try JSONSerialization.jsonObject(with: data, options: [.fragmentsAllowed])
      as? [[String: Any]] ?? []
  }

  private static func run(_ scripts: [String]) throws -> String {
    guard let context = JSContext() else { throw ReadError.script("no context") }

    for script in scripts {
      context.evaluateScript(script)
      if let exception = context.exception { throw ReadError.script(exception.toString()) }
    }
    return context.evaluateScript("JSON.stringify(tests)").toString()
  }
}
