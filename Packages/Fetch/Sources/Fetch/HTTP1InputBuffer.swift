/// The bytes a connection has delivered that the parser has not consumed yet. Consuming moves
/// a position rather than copying, and the consumed bytes are dropped once they are at least
/// half of the storage, so reading a large body costs time in proportion to its size.
struct HTTP1InputBuffer: Sendable {
  private var storage: [UInt8] = []
  private var position = 0

  /// How far a search for the next line feed has already looked, so bytes arriving one at a
  /// time are not searched again and again.
  private var searchedUpTo = 0

  var count: Int { storage.count - position }
  var isEmpty: Bool { count == 0 }

  mutating func append(_ bytes: some Sequence<UInt8>) {
    if position > 0, position * 2 >= storage.count {
      storage.removeFirst(position)
      searchedUpTo -= position
      position = 0
    }
    storage.append(contentsOf: bytes)
  }

  /// The next line, without its LF and a CR right before it, or `nil` when no LF has arrived.
  /// RFC 9112 section 2.2 lets a recipient take a bare LF as a line terminator.
  ///
  /// - Throws: a malformed failure when more than `limit` bytes arrive without an LF.
  mutating func takeLine(limit: Int, what: String) throws(HTTP1Failure) -> [UInt8]? {
    guard var line = try takeLineKeepingCR(limit: limit, what: what) else { return nil }
    if line.last == 0x0D { line.removeLast() }
    return line
  }

  /// The next line without its LF, but with a CR right before the LF kept, so that the caller
  /// can tell CRLF from a bare LF. `nil` when no LF has arrived.
  ///
  /// - Throws: a malformed failure when more than `limit` bytes arrive without an LF.
  mutating func takeLineKeepingCR(limit: Int, what: String) throws(HTTP1Failure) -> [UInt8]? {
    let start = max(position, searchedUpTo)
    guard let lineFeed = storage[start...].firstIndex(of: 0x0A) else {
      searchedUpTo = storage.count
      if count > limit { throw .malformed("\(what) is longer than \(limit) bytes") }
      return nil
    }
    if lineFeed - position > limit { throw .malformed("\(what) is longer than \(limit) bytes") }
    let line = Array(storage[position..<lineFeed])
    position = lineFeed + 1
    searchedUpTo = position
    return line
  }

  /// Up to `limit` of the next bytes.
  mutating func take(atMost limit: Int) -> [UInt8] {
    let end = position + min(limit, count)
    let bytes = Array(storage[position..<end])
    position = end
    searchedUpTo = max(searchedUpTo, position)
    return bytes
  }
}
