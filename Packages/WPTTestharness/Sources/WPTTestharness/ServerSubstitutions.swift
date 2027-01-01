import Foundation

/// wptserve's `sub` pipe, as far as pages read their hosts, ports, and request from it: the
/// server applies it to a file whose name has `.sub.` in it and to one asked for with
/// `pipe=sub`. The values are the server's usual ones, those `TestharnessPage.origin` is on:
/// the caller's fetcher moves them to wherever its server runs. A template this does not know
/// is left as it is.
///
/// https://web-platform-tests.org/writing-tests/server-pipes.html#sub
struct ServerSubstitutions {
  static let host = "web-platform.test"

  /// The other hosts by their aliases: `""` is the browser host.
  static let hosts = ["": host, "alt": "not-web-platform.test"]

  /// The ports of each scheme, in order. The server picks a free one for WebSockets; nothing
  /// is served here, so any will do.
  static let ports = [
    "http": [8000, 8001], "https": [8443, 8444], "h2": [9000], "ws": [8666], "wss": [8667],
  ]

  /// The subdomains by name, as their host names spell them (IDNA for the non-ASCII ones).
  static let subdomains = [
    "www": "www", "www1": "www1", "www2": "www2",
    "天気の良い日": "xn--n8j6ds53lwwkrqhv28a", "élève": "xn--lve-6lad",
  ]

  /// The files whose values wptserve escapes as HTML (`wrap_pipeline`).
  private static let markupExtensions: Set = ["htm", "html", "svg", "xht", "xhtml", "xml"]

  /// The URL the file was asked for at, which `location` and `GET` read.
  private let request: ServerRequest

  /// Whether the values are escaped, as `sub(html)` does.
  private let escapesValues: Bool

  /// The values of the variables set so far in the file, by name (`$id`).
  private var variables: [String: String] = [:]

  private init(request: ServerRequest, escapesValues: Bool) {
    self.request = request
    self.escapesValues = escapesValues
  }

  /// What the server sends for the file `text` asked for at `url`: with its templates
  /// replaced when its name or its query asks for that.
  static func served(_ text: String, at url: String) -> String {
    let request = ServerRequest(url: url)
    guard apply(to: request) else { return text }
    let isPiped = isPiped(request)
    let isMarkup = markupExtensions.contains(
      String(request.path.split(separator: ".").last ?? ""))
    // `pipe=sub` escapes unless it says `sub(none)`.
    let escapesValues = isMarkup || (isPiped && request.parameters["pipe"] != "sub(none)")
    var substitutions = Self(request: request, escapesValues: escapesValues)
    return substitutions.apply(to: text)
  }

  /// Whether the server replaces the templates of the file it sends for `request`: its name
  /// has `.sub.` in it, or its query asks.
  static func apply(to request: ServerRequest) -> Bool {
    let fileName = request.path.split(separator: "/").last ?? ""
    return fileName.contains(".sub.") || isPiped(request)
  }

  private static func isPiped(_ request: ServerRequest) -> Bool {
    request.parameters["pipe"]?.hasPrefix("sub") == true
  }

  /// A `.sub.headers` file's text for a page asked for at `url`, its values as they are.
  static func headers(_ text: String, at url: String) -> String {
    var substitutions = Self(request: ServerRequest(url: url), escapesValues: false)
    return substitutions.apply(to: text)
  }

  /// `text` with every template this knows replaced by its value.
  private mutating func apply(to text: String) -> String {
    var result = ""
    var rest = text[...]
    while let open = rest.range(of: "{{") {
      result += rest[..<open.lowerBound]
      guard let close = rest[open.upperBound...].range(of: "}}") else {
        rest = rest[open.lowerBound...]
        break
      }
      let expression = rest[open.upperBound..<close.lowerBound]
      if let value = value(of: expression.trimmingCharacters(in: .whitespaces)) {
        result += escapesValues ? Self.escaped(value) : value
      } else {
        result += "{{\(expression)}}"
      }
      rest = rest[close.upperBound...]
    }
    return result + rest
  }

  /// The value of `expression`, which `$name:` in front of it also keeps under that name for
  /// the rest of the file; nil for one this does not know.
  private mutating func value(of expression: String) -> String? {
    guard expression.hasPrefix("$") else { return knownValue(of: expression) }
    let parts = expression.split(separator: ":", maxSplits: 1).map(String.init)
    guard parts.count == 2 else { return variables[expression] }
    let value = knownValue(of: parts[1])
    variables[parts[0]] = value
    return value
  }

  /// The value of `name[key][key]`, or of `uuid()`, a new version 4 UUID each time; nil for
  /// one this does not know.
  private func knownValue(of expression: String) -> String? {
    if expression == "uuid()" { return UUID().uuidString.lowercased() }
    let parts = expression.split(separator: "[", omittingEmptySubsequences: false)
    guard let name = parts.first, parts.dropFirst().allSatisfy({ $0.hasSuffix("]") }) else {
      return nil
    }
    let keys = parts.dropFirst().map { String($0.dropLast()) }
    switch (name, keys.count) {
    case ("GET", 1): return request.parameters[keys[0]] ?? ""
    case ("domains", 1): return Self.domain(keys[0], of: Self.host)
    case ("host", 0): return Self.host
    case ("hosts", 2): return Self.hosts[keys[0]].flatMap { Self.domain(keys[1], of: $0) }
    case ("location", 1): return request.location[keys[0]]
    case ("ports", 2): return Self.port(keys[0], index: keys[1])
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

  /// Python's `html.escape` with `quote=True`.
  private static func escaped(_ value: String) -> String {
    value
      .replacing("&", with: "&amp;")
      .replacing("<", with: "&lt;")
      .replacing(">", with: "&gt;")
      .replacing("\"", with: "&quot;")
      .replacing("'", with: "&#x27;")
  }
}
