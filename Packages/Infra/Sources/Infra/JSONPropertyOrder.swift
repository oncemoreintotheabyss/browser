extension InfraValue.OrderedMap {
  /// The entries in the order a JavaScript object's own property keys come in, which is how
  /// Infra's JSON algorithms see a map once it has been through `JSON.parse` or into an object
  /// for `JSON.stringify`: array indices first, from lowest to highest, then the other keys in
  /// the order they were set.
  ///
  /// https://tc39.es/ecma262/#sec-ordinaryownpropertykeys
  var entriesInPropertyOrder: [Entry] {
    var indices: [(index: UInt32, entry: Entry)] = []
    var others: [Entry] = []
    for entry in entries {
      if let index = arrayIndex(entry.key) {
        indices.append((index, entry))
      } else {
        others.append(entry)
      }
    }
    return indices.sorted { $0.index < $1.index }.map(\.entry) + others
  }

  /// The array index `key` is, or nil: a canonical decimal integer below 2^32 - 1, with no
  /// sign and no leading zero.
  ///
  /// https://tc39.es/ecma262/#array-index
  private func arrayIndex(_ key: String) -> UInt32? {
    let digits = key.utf8
    guard (1...10).contains(digits.count),
      digits.allSatisfy({ (UInt8(ascii: "0")...UInt8(ascii: "9")).contains($0) }),
      digits.count == 1 || digits.first != UInt8(ascii: "0"),
      let value = UInt32(key), value < UInt32.max
    else { return nil }
    return value
  }
}
