import Foundation

/// A web-platform-tests `spec.src.json` of the security-features kind (`mixed-content/`,
/// `upgrade-insecure-requests/`): expansions that give an expectation to each combination of
/// dimensions, and exclusions. A dimension's value is `"*"`, a string, a list, or null.
///
/// https://github.com/web-platform-tests/wpt/tree/master/common/security-features
struct SecurityFeaturesSpec {
  /// One combination of the dimensions.
  struct Selection {
    var sourceScheme = "https"
    var sourceContext = "top"
    var deliveryType: String
    var deliveryValue: String?
    var redirection: String
    var subresource: String
    var origin: String

    func value(of key: String) -> String? {
      switch key {
      case "delivery_type": deliveryType
      case "delivery_value": deliveryValue
      case "origin": origin
      case "redirection": redirection
      case "source_context_list": sourceContext
      case "source_scheme": sourceScheme
      case "subresource": subresource
      default: nil
      }
    }
  }

  let expansions: [[String: Any]]
  let exclusions: [[String: Any]]

  /// Reads the file, which has `//` comments and trailing commas, as JSON5.
  init(_ url: URL) throws {
    let object = try JSONSerialization.jsonObject(
      with: Data(contentsOf: url), options: .json5Allowed)
    let root = object as? [String: Any] ?? [:]
    let specification = root["specification"] as? [[String: Any]] ?? []
    expansions = specification.flatMap { $0["test_expansion"] as? [[String: Any]] ?? [] }
    exclusions = root["excluded_tests"] as? [[String: Any]] ?? []
  }

  /// The expectation of the last matching override, else of the last matching default; nil
  /// when the selection is excluded or matches nothing.
  func expectation(_ selection: Selection) -> String? {
    guard !exclusions.contains(where: { Self.matches($0, selection) }) else { return nil }

    let matching = expansions.filter { Self.matches($0, selection) }
    let override = matching.last { $0["expansion"] as? String == "override" }
    return (override ?? matching.last)?["expectation"] as? String
  }

  /// Every value `common/security-features/tools/spec.src.json` allows for a dimension, which
  /// `"*"` stands for.
  static func schemaValues(of key: String) throws -> [String] {
    let url = Suite.url("wpt/common/security-features/tools/spec.src.json")
    let object = try JSONSerialization.jsonObject(
      with: Data(contentsOf: url), options: .json5Allowed)
    let schema = (object as? [String: Any])?["test_expansion_schema"] as? [String: Any]
    return schema?[key] as? [String] ?? []
  }

  /// Every listed value of a dimension across the expansions, in file order, without `"*"`.
  func values(of key: String) -> [String] {
    var seen: [String] = []
    for expansion in expansions {
      let listed = (expansion[key] as? [String]) ?? [(expansion[key] as? String)].compactMap { $0 }
      for value in listed where value != "*" && !seen.contains(value) { seen.append(value) }
    }
    return seen
  }

  static func matches(_ pattern: [String: Any], _ selection: Selection) -> Bool {
    let keys = [
      "delivery_type", "delivery_value", "origin", "redirection", "source_context_list",
      "source_scheme", "subresource",
    ]
    return keys.allSatisfy { key in includes(pattern[key], selection.value(of: key)) }
  }

  static func includes(_ pattern: Any?, _ value: String?) -> Bool {
    switch pattern {
    case let text as String: text == "*" || text == value
    case let list as [Any]: list.contains { ($0 as? String) == value }
    case is NSNull: value == nil
    default: pattern == nil
    }
  }
}
