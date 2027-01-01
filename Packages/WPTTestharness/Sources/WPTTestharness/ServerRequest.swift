import Foundation

/// What wptserve's `sub` pipe reads of the request for a file, from its URL.
struct ServerRequest {
  /// The path, percent-decoded.
  let path: String

  /// `GET`: the query's parameters by name, the first of each, decoded as a form's are.
  let parameters: [String: String]

  /// `location`: the parts of the URL by the names the pipe gives them.
  let location: [String: String]

  init(url: String) {
    let parsed = URL(string: url)
    path = parsed?.path(percentEncoded: false) ?? ""
    let query = Self.query(of: url)
    parameters = Self.parameters(of: query)
    let scheme = parsed?.scheme ?? ""
    let hostname = parsed?.host() ?? ""
    let port = parsed?.port.map(String.init) ?? ""
    let pathname = parsed?.path(percentEncoded: true) ?? ""
    location = [
      "host": "\(hostname):\(port)", "hostname": hostname, "path": pathname,
      "pathname": pathname, "port": port, "query": "?\(query)", "scheme": scheme,
      "server": "\(scheme)://\(hostname):\(port)",
    ]
  }

  /// The query of `url` as it is sent. Foundation's `URL` would encode a second time the
  /// query of a serialized URL that holds a `[`, which the URL Standard leaves as it is.
  private static func query(of url: String) -> String {
    let parts = url.prefix { $0 != "#" }.split(
      separator: "?", maxSplits: 1, omittingEmptySubsequences: false)
    return parts.count > 1 ? String(parts[1]) : ""
  }

  private static func parameters(of query: String) -> [String: String] {
    let pairs = query.split(separator: "&").map { parameter in
      let parts = parameter.split(separator: "=", maxSplits: 1, omittingEmptySubsequences: false)
      return (decoded(parts[0]), parts.count > 1 ? decoded(parts[1]) : "")
    }
    return Dictionary(pairs) { first, _ in first }
  }

  private static func decoded(_ text: Substring) -> String {
    let spaced = text.replacing("+", with: " ")
    return String(spaced).removingPercentEncoding ?? String(spaced)
  }
}
