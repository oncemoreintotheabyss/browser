/// A dynamic table: the most recently added entry first, at index 62 of the index address
/// space. Adding an entry evicts the oldest until it fits; an entry larger than the table
/// empties it.
///
/// https://www.rfc-editor.org/rfc/rfc7541#section-2.3.2
struct HPACKDynamicTable: Sendable {
  /// Newest first.
  private(set) var entries: [HPACKHeaderField] = []
  private(set) var size = 0
  private(set) var maximumSize: Int

  init(maximumSize: Int) {
    self.maximumSize = maximumSize
  }

  /// The entry at a dynamic index, 0 being the newest.
  subscript(index: Int) -> HPACKHeaderField? {
    entries.indices.contains(index) ? entries[index] : nil
  }

  /// https://www.rfc-editor.org/rfc/rfc7541#section-4.4
  mutating func add(_ field: HPACKHeaderField) {
    var entry = field
    entry.isSensitive = false
    evict(toFit: maximumSize - entry.tableSize)
    guard entry.tableSize <= maximumSize else { return }
    entries.insert(entry, at: 0)
    size += entry.tableSize
  }

  /// https://www.rfc-editor.org/rfc/rfc7541#section-4.3
  mutating func resize(to newMaximum: Int) {
    maximumSize = newMaximum
    evict(toFit: newMaximum)
  }

  /// The first dynamic index whose name and value match, and the first whose name matches.
  func match(_ field: HPACKHeaderField) -> (full: Int?, name: Int?) {
    var nameIndex: Int?
    for (index, entry) in entries.enumerated() where entry.name == field.name {
      if entry.value == field.value { return (index, index) }
      if nameIndex == nil { nameIndex = index }
    }
    return (nil, nameIndex)
  }

  private mutating func evict(toFit limit: Int) {
    while size > max(limit, 0), let oldest = entries.popLast() {
      size -= oldest.tableSize
    }
  }
}
