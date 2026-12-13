import Foundation
import URLPattern
import WebURL

/// Reading the values upstream reads by component name.
extension URLPatternDataCase {
  static func patternString(of pattern: URLPattern, _ component: String) -> String? {
    switch component {
    case "hash": pattern.hash
    case "hostname": pattern.hostname
    case "password": pattern.password
    case "pathname": pattern.pathname
    case "port": pattern.port
    case "protocol": pattern.protocol
    case "search": pattern.search
    case "username": pattern.username
    default: nil
    }
  }

  static func componentResult(
    of result: URLPattern.Result, _ component: String
  ) -> URLPattern.ComponentResult {
    switch component {
    case "hash": result.hash
    case "hostname": result.hostname
    case "password": result.password
    case "pathname": result.pathname
    case "port": result.port
    case "protocol": result.protocol
    case "search": result.search
    default: result.username
    }
  }

  /// A base URL's component as upstream reads it from a `URL` object, with
  /// the delimiter the attribute adds taken off.
  static func baseValue(of url: WebURL, _ component: String) -> String? {
    let attributes = url.attributes
    switch component {
    case "hash": return String(attributes.hash.unicodeScalars.dropFirst())
    case "hostname": return attributes.hostname
    case "pathname": return attributes.pathname
    case "port": return attributes.port
    case "protocol": return String(attributes.protocol.unicodeScalars.dropLast())
    case "search": return String(attributes.search.unicodeScalars.dropFirst())
    default: return nil
    }
  }

  /// The components of an input given as components, by name.
  static func fields(of input: URLPattern.Input) -> [String: String] {
    guard case .components(let components) = input else { return [:] }
    let pairs: [(String, String?)] = [
      ("hash", components.hash),
      ("hostname", components.hostname),
      ("password", components.password),
      ("pathname", components.pathname),
      ("port", components.port),
      ("protocol", components.protocol),
      ("search", components.search),
      ("username", components.username),
    ]
    return Dictionary(
      uniqueKeysWithValues: pairs.compactMap { name, value in value.map { (name, $0) } })
  }

  /// `JSON.stringify`, with keys sorted, which is enough to tell cases
  /// apart; `undefined` for a missing value.
  static func json(_ value: Any?) -> String {
    guard let value else { return "undefined" }
    let options: JSONSerialization.WritingOptions = [
      .fragmentsAllowed, .sortedKeys, .withoutEscapingSlashes,
    ]
    guard let data = try? JSONSerialization.data(withJSONObject: value, options: options) else {
      return "undefined"
    }
    return String(decoding: data, as: UTF8.self)
  }
}
