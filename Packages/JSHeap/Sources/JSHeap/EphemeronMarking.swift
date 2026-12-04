/// The collector's handling of internal slots that hold values weakly:
/// ephemerons (WeakMap, WeakSet, WeakRef) and FinalizationRegistry cells.
///
/// An ephemeron's value is marked only once its key is, which can take
/// several rounds: a value may be the key of another ephemeron. After
/// marking, entries whose keys died are removed, and cells whose targets
/// died move their held values to `finalized`.
///
/// ECMA-262 section 9.10.3: <https://tc39.es/ecma262/#sec-liveness>
extension JSHeap {
  /// The values of ephemerons whose keys are marked and whose values are
  /// not yet, in objects this collection marked.
  func valuesOfLiveEphemerons() -> [JSValue] {
    var values: [JSValue] = []
    for (index, slots) in internalSlots
    where !slots.ephemerons.isEmpty && objects.isMarked(index) {
      for (key, value) in slots.ephemerons where !isUnmarkedCell(key) && isUnmarkedCell(value) {
        values.append(value)
      }
    }
    return values
  }

  /// Removes ephemerons whose keys died and finalizes cells whose targets
  /// died, in objects that survive this collection.
  mutating func clearDeadWeakSlots() {
    for index in Array(internalSlots.keys) where objects.isMarked(index) {
      guard let slots = internalSlots[index],
        !slots.ephemerons.isEmpty || !slots.weakCells.isEmpty
      else { continue }
      internalSlots[index]!.ephemerons = slots.ephemerons.filter { !isUnmarkedCell($0.key) }
      var cells: [WeakCell] = []
      for var cell in slots.weakCells {
        if isUnmarkedCell(cell.target) {
          internalSlots[index]!.finalized.append(cell.heldValue)
          continue
        }
        if isUnmarkedCell(cell.unregisterToken) { cell.unregisterToken = .undefined }
        cells.append(cell)
      }
      internalSlots[index]!.weakCells = cells
    }
  }
}
