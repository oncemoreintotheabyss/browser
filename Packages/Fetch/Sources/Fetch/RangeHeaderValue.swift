/// The result of "parse a single range header value": a start, an end, or both.
///
/// https://fetch.spec.whatwg.org/#simple-range-header-value
public struct RangeHeaderValue: Sendable, Hashable {
  public var start: Int?
  public var end: Int?

  /// `nil` for failure.
  public init?(parsing value: String, allowingWhitespace: Bool) {
    let data = Array(value.unicodeScalars)
    let prefix = Array("bytes".unicodeScalars)
    guard data.starts(with: prefix) else { return nil }
    var position = prefix.count
    func skipWhitespace() {
      guard allowingWhitespace else { return }
      while position < data.count, HTTPByte.isTabOrSpace(data[position]) { position += 1 }
    }
    func collectDigits() -> Int? {
      let start = position
      while position < data.count, ("0"..."9").contains(data[position]) { position += 1 }
      return position > start ? Int(HTTPByte.string(data[start..<position])) ?? Int.max : nil
    }
    skipWhitespace()
    guard position < data.count, data[position] == "=" else { return nil }
    position += 1
    skipWhitespace()
    let rangeStart = collectDigits()
    skipWhitespace()
    guard position < data.count, data[position] == "-" else { return nil }
    position += 1
    skipWhitespace()
    let rangeEnd = collectDigits()
    guard position == data.count, rangeStart != nil || rangeEnd != nil else { return nil }
    if let rangeStart, let rangeEnd, rangeStart > rangeEnd { return nil }
    start = rangeStart
    end = rangeEnd
  }
}
