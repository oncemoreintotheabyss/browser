/// The atom table: one string cell per distinct sequence of code units used
/// as a property key, so comparing two keys is comparing two indices.
///
/// The table is weak. An atom that nothing else refers to is removed from it
/// when the collector sweeps the atom's cell.
extension JSHeap {
  /// The atom for `units`, made if there is none yet.
  public mutating func atom(_ units: some Collection<UInt16>) -> JSString {
    let key = ContiguousArray(units)
    if let index = atoms[key] { return JSString(index: index) }
    noteAllocation()
    let index = strings.allocate(StringRow(units: key, isAtom: true))
    atoms[key] = index
    return JSString(index: index)
  }

  /// The atom for the UTF-16 code units of `string`.
  public mutating func atom(_ string: String) -> JSString {
    atom(string.utf16)
  }

  /// The atom with the same code units as `string`. If there is none yet,
  /// `string` itself becomes the atom, without a copy.
  public mutating func atomize(_ string: JSString) -> JSString {
    if strings[string.index].isAtom { return string }
    let units = strings[string.index].units
    if let index = atoms[units] { return JSString(index: index) }
    strings[string.index].isAtom = true
    atoms[units] = string.index
    return string
  }

  public func isAtom(_ string: JSString) -> Bool {
    strings[string.index].isAtom
  }
}
