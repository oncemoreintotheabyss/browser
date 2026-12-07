import HPACK

/// A decoder's dynamic table (RFC 9204 section 3.2): entries by absolute index, the first
/// inserted 0, within a capacity the encoder sets; the oldest are evicted to make room.
///
/// https://www.rfc-editor.org/rfc/rfc9204#section-3.2
struct QPACKDynamicTable: Sendable {
  /// Entries still in the table, oldest first.
  private var entries: [HPACKHeaderField] = []
  private(set) var size = 0
  private(set) var capacity = 0
  /// How many entries have ever been inserted: the next absolute index.
  private(set) var insertCount = 0
  let maximumCapacity: Int

  init(maximumCapacity: Int) {
    self.maximumCapacity = maximumCapacity
  }

  /// The absolute index of the oldest entry still in the table.
  var firstIndex: Int { insertCount - entries.count }

  func field(absolute index: Int) throws(QPACKFailure) -> HPACKHeaderField {
    guard index >= firstIndex, index < insertCount else {
      throw .invalid("dynamic index \(index), outside \(firstIndex)..<\(insertCount)")
    }
    return entries[index - firstIndex]
  }

  /// https://www.rfc-editor.org/rfc/rfc9204#section-3.2.3
  mutating func setCapacity(_ newCapacity: Int) throws(QPACKFailure) {
    guard newCapacity <= maximumCapacity else { throw .invalid("a capacity of \(newCapacity)") }
    capacity = newCapacity
    evict(toFit: newCapacity)
  }

  /// https://www.rfc-editor.org/rfc/rfc9204#section-3.2.1
  mutating func insert(_ field: HPACKHeaderField) throws(QPACKFailure) {
    var entry = field
    entry.isSensitive = false
    guard entry.tableSize <= capacity else { throw .invalid("an entry larger than the table") }
    evict(toFit: capacity - entry.tableSize)
    entries.append(entry)
    size += entry.tableSize
    insertCount += 1
  }

  private mutating func evict(toFit limit: Int) {
    while size > limit, !entries.isEmpty {
      size -= entries.removeFirst().tableSize
    }
  }
}
