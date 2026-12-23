import Foundation

/// wptserve's `sub` pipe, as far as pages read their hosts and ports from it: the server
/// applies it to a file whose name has `.sub.` in it and to one asked for with `pipe=sub`.
/// The values are the server's usual ones, those `TestharnessPage.origin` is on: the
/// caller's fetcher moves them to wherever its server runs. A template this does not know is
/// left as it is.
///
/// https://web-platform-tests.org/writing-tests/server-pipes.html#sub
struct ServerSubstitutions {
  static let host = "web-platform.test"

  /// The other hosts by their aliases: `""` is the browser host.
  static let hosts = ["": host, "alt": "not-web-platform.test"]

  /// The ports of each scheme, in order.
  static let ports = ["http": [8000, 8001], "https": [8443, 8444], "h2": [9000]]

  /// The subdomains by name, as their host names spell them (IDNA for the non-ASCII ones).
  static let subdomains = [
    "www": "www", "www1": "www1", "www2": "www2",
    "天気の良い日": "xn--n8j6ds53lwwkrqhv28a", "élève": "xn--lve-6lad",
  ]

  /// Whether the server substitutes the file at `path`, asked for as `source`.
  static func applies(toPath path: String, source: String = "") -> Bool {
    let fileName = path.split(separator: "/").last ?? ""
    return fileName.contains(".sub.") || source.contains("pipe=sub")
  }

  /// `text` with every template this knows replaced by its value.
  static func apply(to text: String) -> String {
    var result = ""
    var rest = text[...]
    while let open = rest.range(of: "{{") {
      result += rest[..<open.lowerBound]
      guard let close = rest[open.upperBound...].range(of: "}}") else {
        rest = rest[open.lowerBound...]
        break
      }
      let expression = rest[open.upperBound..<close.lowerBound]
      result += value(of: expression.trimmingCharacters(in: .whitespaces)) ?? "{{\(expression)}}"
      rest = rest[close.upperBound...]
    }
    return result + rest
  }

  /// The value of `name[key][key]`, or of `uuid()`, a new version 4 UUID each time; nil for
  /// one this does not know.
  static func value(of expression: String) -> String? {
    if expression == "uuid()" { return UUID().uuidString.lowercased() }
    let parts = expression.split(separator: "[", omittingEmptySubsequences: false)
    guard let name = parts.first, parts.dropFirst().allSatisfy({ $0.hasSuffix("]") }) else {
      return nil
    }
    let keys = parts.dropFirst().map { String($0.dropLast()) }
    switch (name, keys.count) {
    case ("host", 0): return host
    case ("domains", 1): return domain(keys[0], of: host)
    case ("hosts", 2): return hosts[keys[0]].flatMap { domain(keys[1], of: $0) }
    case ("ports", 2): return port(keys[0], index: keys[1])
    default: return nil
    }
  }

  private static func domain(_ subdomain: String, of host: String) -> String? {
    if subdomain.isEmpty { return host }
    return subdomains[subdomain].map { "\($0).\(host)" }
  }

  private static func port(_ scheme: String, index: String) -> String? {
    guard let index = Int(index), let ports = ports[scheme], ports.indices.contains(index) else {
      return nil
    }
    return String(ports[index])
  }
}
