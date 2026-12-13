import Foundation
import URLPattern
import WebURL

/// One case of upstream's `urlpatterntestdata.json`, checked the way
/// `urlpatterntests.js` checks it: the constructor, then every component's
/// pattern string, then `test()` and `exec()`.
struct URLPatternDataCase {
  /// The components upstream compares, in its order.
  static let componentNames = [
    "protocol", "username", "password", "hostname", "port", "pathname", "search", "hash",
  ]

  /// For each component, those whose presence in the pattern's dictionary
  /// keeps the component from coming from the base URL.
  private static let earlierComponents: [String: [String]] = [
    "hash": ["protocol", "hostname", "port", "pathname", "search"],
    "hostname": ["protocol"],
    "password": [],
    "pathname": ["protocol", "hostname", "port"],
    "port": ["protocol", "hostname"],
    "protocol": [],
    "search": ["protocol", "hostname", "port", "pathname"],
    "username": [],
  ]

  var fields: [String: Any]

  private var pattern: [Any] { fields["pattern"] as? [Any] ?? [] }
  private var inputs: [Any] { fields["inputs"] as? [Any] ?? [] }
  private var exactlyEmptyComponents: [String] {
    fields["exactly_empty_components"] as? [String] ?? []
  }

  /// Upstream's subtest name: the pattern and the inputs, as JSON.
  var name: String {
    "Pattern: \(Self.json(fields["pattern"])) Inputs: \(Self.json(fields["inputs"]))"
  }

  func passes() -> Bool {
    let arguments = URLPatternArguments(values: pattern)
    if fields["expected_obj"] as? String == "error" {
      return (try? arguments.makePattern()) == nil
    }
    guard let urlPattern = try? arguments.makePattern() else { return false }
    guard Self.componentNames.allSatisfy({ hasExpectedPatternString(urlPattern, $0) }) else {
      return false
    }
    return matchesAsExpected(urlPattern)
  }

  private func hasExpectedPatternString(_ urlPattern: URLPattern, _ component: String) -> Bool {
    let actual = Self.patternString(of: urlPattern, component)
    if let expected = (fields["expected_obj"] as? [String: Any])?[component] as? String {
      return actual == expected
    }
    return actual == defaultPatternString(component)
  }

  /// The pattern string upstream expects when the case gives none.
  private func defaultPatternString(_ component: String) -> String? {
    let dictionary = pattern.first as? [String: Any]
    if exactlyEmptyComponents.contains(component) {
      return ""
    }
    // JavaScript's truthiness: an empty string does not count.
    if let value = dictionary?[component] as? String, !value.isEmpty {
      return value
    }
    let earlier = Self.earlierComponents[component] ?? []
    if let dictionary, earlier.contains(where: { dictionary[$0] != nil }) {
      return "*"
    }
    guard let baseURLString, component != "username", component != "password" else {
      return "*"
    }
    guard let baseURL = WebURL(baseURLString) else { return nil }
    return Self.baseValue(of: baseURL, component)
  }

  private var baseURLString: String? {
    if let baseURL = (pattern.first as? [String: Any])?["baseURL"] as? String {
      return baseURL
    }
    return pattern.count > 1 ? pattern[1] as? String : nil
  }

  private func matchesAsExpected(_ urlPattern: URLPattern) -> Bool {
    let arguments = URLPatternArguments(values: inputs)
    let expectedMatch = fields["expected_match"]
    if expectedMatch as? String == "error" {
      return Self.throwsAnError { try arguments.test(urlPattern) }
        && Self.throwsAnError { try arguments.exec(urlPattern) }
    }
    let expectedObject = expectedMatch as? [String: Any]
    guard let tested = try? arguments.test(urlPattern), tested == (expectedObject != nil) else {
      return false
    }
    let result: URLPattern.Result?
    do {
      result = try arguments.exec(urlPattern)
    } catch {
      return false
    }
    guard let expectedObject else { return result == nil }
    guard let result else { return false }
    let expectedInputs = expectedObject["inputs"] as? [Any] ?? inputs
    return hasInputs(result.inputs, expectedInputs)
      && Self.componentNames.allSatisfy { component in
        hasComponentResult(Self.componentResult(of: result, component), component, expectedObject)
      }
  }

  private static func throwsAnError<Value>(_ body: () throws -> Value) -> Bool {
    do {
      _ = try body()
      return false
    } catch {
      return true
    }
  }

  private func hasInputs(_ actual: [URLPattern.Input], _ expected: [Any]) -> Bool {
    guard actual.count == expected.count else { return false }
    return zip(actual, expected).allSatisfy { input, expectedInput in
      switch input {
      case .string(let string):
        return string == expectedInput as? String
      case .components:
        let expectedFields = expectedInput as? [String: Any] ?? [:]
        let fields = Self.fields(of: input)
        return Self.componentNames.allSatisfy { fields[$0] == expectedFields[$0] as? String }
      }
    }
  }

  private func hasComponentResult(
    _ actual: URLPattern.ComponentResult, _ component: String, _ expectedMatch: [String: Any]
  ) -> Bool {
    var expectedInput = ""
    var expectedGroups: [String: String?] =
      exactlyEmptyComponents.contains(component) ? [:] : ["0": ""]
    if let expected = expectedMatch[component] as? [String: Any] {
      expectedInput = expected["input"] as? String ?? ""
      let groups = expected["groups"] as? [String: Any] ?? [:]
      // The data file writes `undefined` as null.
      expectedGroups = groups.mapValues { $0 as? String }
    }
    let actualGroups = Dictionary(uniqueKeysWithValues: actual.groups.map { ($0.name, $0.value) })
    return actual.input == expectedInput && actualGroups == expectedGroups
  }
}
