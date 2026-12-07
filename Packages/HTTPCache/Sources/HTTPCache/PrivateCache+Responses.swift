import Fetch

extension PrivateCache {
  /// Fields a 304 does not update in a stored response (RFC 9111 section 3.2): the ones about
  /// the connection, and `Content-Length`, which describes the 304's own empty content.
  static let fieldsNotFreshened: Set<String> = [
    "connection", "content-length", "keep-alive", "proxy-connection", "te", "trailer",
    "transfer-encoding", "upgrade",
  ]

  /// Section 3.1: the fields a cache stores: not `Connection`, the fields it lists, or the
  /// other fields about the connection.
  static func storedFields(_ headerList: HeaderList) -> [CacheEntry.Field] {
    let listed = (headerList.getDecodeAndSplit("Connection") ?? []).map { $0.lowercased() }
    let omitted = fieldsNotFreshened.subtracting(["content-length"]).union(listed)
    return headerList.filter { !omitted.contains($0.name.lowercased()) }
      .map { CacheEntry.Field(name: $0.name, value: $0.value) }
  }

  /// Section 4: the response a stored entry is served as, with `Age` (section 5.1), and
  /// without the fields a qualified `no-cache` names (section 5.2.2.4). A `HEAD` request gets
  /// no body.
  static func response(_ entry: CacheEntry, age: Int, for request: Request) -> Response {
    var headerList = entry.headerList
    let unshared = CacheControl(headerList).argument("no-cache")?.split(separator: ",") ?? []
    for name in unshared {
      headerList.delete(name.trimmingCharacters(in: .whitespaces))
    }
    headerList.set(name: "Age", value: String(max(0, age)))
    let body = request.method == .head ? [] : entry.body
    return Response(
      status: entry.status,
      statusMessage: entry.statusMessage,
      headerList: headerList,
      body: .bytes(body)
    )
  }

  /// Section 3.2: the stored fields, with every field the 304 has replacing the stored
  /// fields of that name.
  static func freshenedHeaders(_ stored: [CacheEntry.Field], with notModified: HeaderList)
    -> [CacheEntry.Field]
  {
    let updates = notModified.filter { !fieldsNotFreshened.contains($0.name.lowercased()) }
    let updatedNames = Set(updates.map { $0.name.lowercased() })
    var fields = stored.filter { !updatedNames.contains($0.name.lowercased()) }
    fields += updates.map { CacheEntry.Field(name: $0.name, value: $0.value) }
    return fields
  }
}
