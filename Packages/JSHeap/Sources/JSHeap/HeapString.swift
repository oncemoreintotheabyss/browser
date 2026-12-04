/// A string cell: its UTF-16 code units, which may include lone surrogates,
/// and whether it is the atom for those units.
///
/// ECMA-262 section 6.1.4: <https://tc39.es/ecma262/#sec-ecmascript-language-types-string-type>
struct StringRow {
  var units: ContiguousArray<UInt16>
  var isAtom: Bool

  static let dead = Self(units: [], isAtom: false)
}

extension JSHeap {
  /// A new string cell holding `units`.
  public mutating func makeString(_ units: some Collection<UInt16>) -> JSString {
    noteAllocation()
    return JSString(
      index: strings.allocate(StringRow(units: ContiguousArray(units), isAtom: false)))
  }

  /// A new string cell holding the UTF-16 code units of `string`.
  public mutating func makeString(_ string: String) -> JSString {
    makeString(string.utf16)
  }

  public func codeUnits(of string: JSString) -> ContiguousArray<UInt16> {
    strings[string.index].units
  }

  /// The String's length: its number of code units.
  public func length(of string: JSString) -> Int {
    strings[string.index].units.count
  }

  /// Whether two strings have the same code units.
  public func stringsEqual(_ left: JSString, _ right: JSString) -> Bool {
    if left == right { return true }
    if strings[left.index].isAtom && strings[right.index].isAtom { return false }
    return strings[left.index].units == strings[right.index].units
  }

  /// The string as a Swift `String`. Swift strings cannot hold a lone
  /// surrogate, so each one becomes U+FFFD REPLACEMENT CHARACTER.
  public func repairedSwiftString(of string: JSString) -> String {
    String(decoding: strings[string.index].units, as: UTF16.self)
  }
}
