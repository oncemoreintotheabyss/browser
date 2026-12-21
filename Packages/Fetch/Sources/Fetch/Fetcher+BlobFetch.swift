extension Fetcher {
  /// Scheme fetch for a `blob:` URL: the entry's bytes for a `GET`, all of them or the one
  /// range a `Range` header asks for. No entry, another method, or a range that cannot be
  /// satisfied is a network error.
  ///
  /// https://fetch.spec.whatwg.org/#scheme-fetch (the "blob" branch)
  static func blobFetch(_ request: Request) -> Response {
    guard request.method == .get, request.urlList.count == 1, let entry = request.blobURLEntry
    else {
      return .networkError("\(request.currentURL.serialized) has no blob to fetch with GET")
    }
    let fullLength = entry.bytes.count
    guard let range = request.headerList.get("Range") else {
      return Response(
        statusMessage: "OK",
        headerList: [("Content-Length", String(fullLength)), ("Content-Type", entry.type)],
        body: .bytes(entry.bytes))
    }
    guard let value = RangeHeaderValue(parsing: range, allowingWhitespace: true),
      let (start, end) = blobRange(value, fullLength: fullLength)
    else {
      return .networkError("the Range header asks for bytes the blob does not have")
    }
    let sliced = Array(entry.bytes[start...end])
    return Response(
      status: 206,
      statusMessage: "Partial Content",
      headerList: [
        ("Content-Length", String(sliced.count)), ("Content-Type", entry.type),
        ("Content-Range", "bytes \(start)-\(end)/\(fullLength)"),
      ],
      body: .bytes(sliced))
  }

  /// The first and last byte a range asks for, or nil when none of them is in the blob.
  static func blobRange(_ value: RangeHeaderValue, fullLength: Int) -> (Int, Int)? {
    guard let start = value.start else {
      guard let suffix = value.end, suffix > 0, fullLength > 0 else { return nil }
      return (max(0, fullLength - suffix), fullLength - 1)
    }
    guard start < fullLength else { return nil }
    return (start, min(value.end ?? (fullLength - 1), fullLength - 1))
  }
}
