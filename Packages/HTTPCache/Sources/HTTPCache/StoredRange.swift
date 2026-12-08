import Fetch

/// The bytes a stored response holds of its resource: all of them for a 200, or the span a
/// 206's `Content-Range` gives (RFC 9110 section 14.4), and how a request's single range
/// (section 14.1.2) is answered from them.
///
/// https://www.rfc-editor.org/rfc/rfc9110#section-14
struct StoredRange: Equatable {
  /// The position of the first stored byte in the resource.
  var first: Int
  /// The position of the last stored byte.
  var last: Int
  /// The resource's length, when known.
  var completeLength: Int?

  /// The span of a stored response, or nil when it is neither a 200 nor a 206 whose
  /// `Content-Range` is valid and matches its body's length.
  init?(status: Int, headerList: HeaderList, bodyLength: Int) {
    switch status {
    case 200:
      first = 0
      last = bodyLength - 1
      completeLength = bodyLength
    case 206:
      guard let value = headerList.get("Content-Range"), let range = Self.contentRange(value),
        range.last - range.first + 1 == bodyLength
      else { return nil }
      self = range
    default:
      return nil
    }
  }

  init(first: Int, last: Int, completeLength: Int?) {
    self.first = first
    self.last = last
    self.completeLength = completeLength
  }

  /// `bytes first-last/complete-length`, or `bytes first-last/*`.
  static func contentRange(_ value: String) -> StoredRange? {
    guard value.hasPrefix("bytes ") else { return nil }
    let parts = value.dropFirst(6).split(separator: "/", omittingEmptySubsequences: false)
    guard parts.count == 2 else { return nil }
    let bounds = parts[0].split(separator: "-", omittingEmptySubsequences: false)
    guard bounds.count == 2, let first = Int(bounds[0]), let last = Int(bounds[1]), first <= last
    else { return nil }
    let length = parts[1] == "*" ? nil : Int(parts[1])
    guard parts[1] == "*" || length.map({ last < $0 }) == true else { return nil }
    return StoredRange(first: first, last: last, completeLength: length)
  }

  /// The span of the resource a request's range asks for, if these stored bytes hold all of
  /// it: a suffix or an open-ended range needs the resource's length.
  func answering(_ range: RangeHeaderValue) -> StoredRange? {
    let wanted: (first: Int, last: Int)
    switch (range.start, range.end) {
    case (let start?, let end?):
      wanted = (start, completeLength.map { min(end, $0 - 1) } ?? end)
    case (let start?, nil):
      guard let completeLength else { return nil }
      wanted = (start, completeLength - 1)
    case (nil, let suffix?):
      guard let completeLength, suffix > 0 else { return nil }
      wanted = (max(0, completeLength - suffix), completeLength - 1)
    case (nil, nil):
      return nil
    }
    guard wanted.first <= wanted.last, wanted.first >= first, wanted.last <= last else {
      return nil
    }
    return StoredRange(first: wanted.first, last: wanted.last, completeLength: completeLength)
  }

  /// The `Content-Range` value for this span.
  var contentRange: String {
    "bytes \(first)-\(last)/\(completeLength.map(String.init) ?? "*")"
  }
}
