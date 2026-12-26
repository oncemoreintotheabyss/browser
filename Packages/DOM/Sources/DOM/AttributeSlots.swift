/// Where attributes are stored: every attribute of every element in one array
/// owned by the tree, `attributeSlots`, with each element record holding the
/// range of its own (see the package's `AGENT.md`, "Attributes in one array
/// for the whole tree").
///
/// An element's attributes are contiguous and in order. Adding one to an
/// element whose range is not at the end of the array moves the range there
/// first; the slots it leaves behind are unused until the array is compacted.
/// A parser adds an element's attributes right after creating it, so nothing
/// moves while a page is built.
extension DOMTree {
  /// The attributes of the element whose record is at `payload`.
  func attributeSlots(ofElementAt payload: Int) -> ArraySlice<Attribute> {
    attributeSlots[attributeRange(ofElementAt: payload)]
  }

  /// The attribute at `index` among the attributes of the element whose record
  /// is at `payload`.
  func attributeSlot(_ index: Int, ofElementAt payload: Int) -> Attribute {
    attributeSlots[Int(elements[payload].attributeStart) + index]
  }

  /// The positions in `attributeSlots` of the attributes of the element whose
  /// record is at `payload`. An element without attributes has the empty range
  /// at 0: the array may since have become shorter than where its own were.
  func attributeRange(ofElementAt payload: Int) -> Range<Int> {
    guard elements[payload].attributeCount > 0 else { return 0..<0 }
    let start = Int(elements[payload].attributeStart)
    return start..<(start + Int(elements[payload].attributeCount))
  }

  /// Adds `attribute` after the last attribute of the element whose record is
  /// at `payload`.
  mutating func appendAttributeSlot(_ attribute: Attribute, toElementAt payload: Int) {
    let range = attributeRange(ofElementAt: payload)
    if range.isEmpty {
      elements[payload].attributeStart = UInt32(attributeSlots.count)
    } else if range.upperBound != attributeSlots.count {
      // One at a time: appending a slice of the array to itself would copy
      // the whole array, because the slice shares its storage.
      for position in range {
        attributeSlots.append(attributeSlots[position])
      }
      elements[payload].attributeStart = UInt32(attributeSlots.count - range.count)
      emptyAttributeSlots(range)
    }
    precondition(
      attributeSlots.count < Int(UInt32.max),
      "a DOMTree holds at most 2^32 - 1 attributes"
    )
    attributeSlots.append(attribute)
    elements[payload].attributeCount += 1
    compactAttributeSlotsWhenMostlyUnused()
  }

  /// Removes the attribute at `index` among the attributes of the element
  /// whose record is at `payload`, and returns it. The ones after it move up.
  mutating func removeAttributeSlot(at index: Int, ofElementAt payload: Int) -> Attribute {
    let range = attributeRange(ofElementAt: payload)
    let removed = attributeSlots[range.lowerBound + index]
    for position in (range.lowerBound + index)..<(range.upperBound - 1) {
      attributeSlots[position] = attributeSlots[position + 1]
    }
    elements[payload].attributeCount -= 1
    if range.upperBound == attributeSlots.count {
      attributeSlots.removeLast()
    } else {
      emptyAttributeSlots((range.upperBound - 1)..<range.upperBound)
    }
    compactAttributeSlotsWhenMostlyUnused()
    return removed
  }

  /// Removes every attribute of the element whose record is at `payload`,
  /// without recording anything: for freeing the element.
  mutating func removeAttributeSlots(ofElementAt payload: Int) {
    emptyAttributeSlots(attributeRange(ofElementAt: payload))
    elements[payload].attributeCount = 0
    compactAttributeSlotsWhenMostlyUnused()
  }

  /// Releases the strings held in `range`, which no element uses any more.
  private mutating func emptyAttributeSlots(_ range: Range<Int>) {
    for position in range {
      attributeSlots[position] = Attribute(localName: "", value: "")
    }
    unusedAttributeSlotCount += range.count
  }

  /// Moves every element's attributes together, in the order of the element
  /// records, when more than half the slots are unused. Only called between
  /// operations, never while an element's range is being moved.
  private mutating func compactAttributeSlotsWhenMostlyUnused() {
    let isMostlyUnused =
      unusedAttributeSlotCount > 1_024 && unusedAttributeSlotCount > attributeSlots.count / 2
    guard isMostlyUnused else { return }
    var compacted = ContiguousArray<Attribute>()
    compacted.reserveCapacity(attributeSlots.count - unusedAttributeSlotCount)
    for payload in elements.indices {
      let range = attributeRange(ofElementAt: payload)
      elements[payload].attributeStart = UInt32(compacted.count)
      compacted.append(contentsOf: attributeSlots[range])
    }
    attributeSlots = compacted
    unusedAttributeSlotCount = 0
  }
}
