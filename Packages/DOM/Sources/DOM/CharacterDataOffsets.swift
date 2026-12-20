import Infra

/// The `CharacterData` methods that take offsets. Offsets and counts are in
/// UTF-16 code units, as scripts see strings. An offset that would split a
/// surrogate pair leaves half of it, which a Swift `String` cannot hold, so
/// that half becomes U+FFFD (see the package's `AGENT.md`, "Character data
/// offsets count UTF-16 code units").
///
/// Every change goes through ``setData(_:of:)``, so each one is recorded.
extension DOMTree {
  /// How long the data of `node` is, in UTF-16 code units, as
  /// `CharacterData.length` returns it, or nil when `node` holds no character
  /// data.
  ///
  /// https://dom.spec.whatwg.org/#dom-characterdata-length
  public func dataLength(of node: NodeID) -> Int? {
    data(of: node)?.utf16.count
  }

  /// `count` code units of the data of `node` from `offset`, as
  /// `CharacterData.substringData()` returns them: fewer when the data ends
  /// first, or when `count` is negative. Nil when `node` holds no character
  /// data.
  ///
  /// Throws `indexSize` when `offset` is negative or past the end.
  ///
  /// https://dom.spec.whatwg.org/#concept-cd-substring
  public func substringData(of node: NodeID, offset: Int, count: Int) throws(DOMError) -> String? {
    guard let data = data(of: node) else { return nil }
    let length = try codeUnitCount(of: data, offset: offset, count: count)
    return data.codeUnitSubstring(from: offset, length: length)
  }

  /// Adds `data` at the end of the data of `node`, as
  /// `CharacterData.appendData()` does.
  ///
  /// https://dom.spec.whatwg.org/#dom-characterdata-appenddata
  public mutating func appendData(_ data: String, to node: NodeID) {
    guard let old = self.data(of: node) else { return }
    setData(old + data, of: node)
  }

  /// Inserts `data` into the data of `node` before the code unit at `offset`,
  /// as `CharacterData.insertData()` does.
  ///
  /// Throws `indexSize` when `offset` is negative or past the end.
  ///
  /// https://dom.spec.whatwg.org/#dom-characterdata-insertdata
  public mutating func insertData(_ data: String, at offset: Int, into node: NodeID)
    throws(DOMError)
  {
    try replaceData(of: node, offset: offset, count: 0, with: data)
  }

  /// Removes `count` code units of the data of `node` from `offset`, as
  /// `CharacterData.deleteData()` does: to the end when the data ends first
  /// or `count` is negative.
  ///
  /// Throws `indexSize` when `offset` is negative or past the end.
  ///
  /// https://dom.spec.whatwg.org/#dom-characterdata-deletedata
  public mutating func deleteData(of node: NodeID, offset: Int, count: Int) throws(DOMError) {
    try replaceData(of: node, offset: offset, count: count, with: "")
  }

  /// Replaces `count` code units of the data of `node` from `offset` with
  /// `data`, as `CharacterData.replaceData()` does: to the end when the data
  /// ends first or `count` is negative. Does nothing when `node` holds no
  /// character data.
  ///
  /// Throws `indexSize` when `offset` is negative or past the end.
  ///
  /// https://dom.spec.whatwg.org/#concept-cd-replace
  public mutating func replaceData(
    of node: NodeID,
    offset: Int,
    count: Int,
    with data: String
  ) throws(DOMError) {
    guard let old = self.data(of: node) else { return }
    let range = try codeUnitRange(of: old, offset: offset, count: count)
    let units = old.utf16
    var replaced = Array(units[..<range.lowerBound])
    replaced.append(contentsOf: data.utf16)
    replaced.append(contentsOf: units[range.upperBound...])
    setData(String(decoding: replaced, as: UTF16.self), of: node)
  }

  /// How many code units of `data` from `offset` there are to take: `count`,
  /// or to the end when the data ends first or `count` is negative.
  ///
  /// Throws `indexSize` when `offset` is negative or past the end.
  func codeUnitCount(of data: String, offset: Int, count: Int) throws(DOMError) -> Int {
    let length = data.utf16.count
    guard offset >= 0, offset <= length else { throw .indexSize }
    let available = length - offset
    return count < 0 || count > available ? available : count
  }

  /// The code units of `data` from `offset`, `count` of them or to the end.
  ///
  /// Throws `indexSize` when `offset` is negative or past the end.
  func codeUnitRange(
    of data: String,
    offset: Int,
    count: Int
  ) throws(DOMError) -> Range<String.Index> {
    let taken = try codeUnitCount(of: data, offset: offset, count: count)
    let units = data.utf16
    let start = units.index(units.startIndex, offsetBy: offset)
    return start..<units.index(start, offsetBy: taken)
  }
}
