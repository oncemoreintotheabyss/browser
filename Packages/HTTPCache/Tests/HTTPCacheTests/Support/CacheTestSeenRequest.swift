/// One request the cache tests' server saw: an entry of `handle-test.mjs`'s `serverState`.
struct CacheTestSeenRequest: Decodable, Sendable {
  /// `nil` when the client did not number it.
  var requestNumber: Int?
  var method: String
  /// By lowercase name, as Node gives them.
  var headers: [String: String]
  /// The response header fields the checks compare with what the client got: each its name,
  /// then its value, or a list of its values.
  var savedHeaders: [[JSONValue]]

  enum CodingKeys: String, CodingKey {
    case headers = "request_headers"
    case method = "request_method"
    case requestNumber = "request_num"
    case savedHeaders = "response_headers"
  }

  func header(_ name: String) -> String? { headers[name.lowercased()] }
}
