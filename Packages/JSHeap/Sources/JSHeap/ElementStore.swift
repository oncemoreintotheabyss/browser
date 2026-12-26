/// The properties of an object whose keys are array indices, kept apart from
/// its named properties.
///
/// `dense` holds data properties with the default attributes (writable,
/// enumerable, configurable) at their own positions, with `JSValue.empty` for
/// a hole. Everything else (other attributes, accessors, and indices too far
/// past the end of `dense`) is in `sparse`. An index is in one or the other,
/// never both.
///
/// For an array, `length` and `lengthWritable` are its `length` property.
struct ElementStore {
  /// How far past the end of `dense` an index may be and still extend it with
  /// holes rather than go to `sparse`.
  static let maximumHoleRun = 1_024

  var dense: [JSValue] = []
  var sparse: [UInt32: OwnProperty] = [:]
  var length: UInt32 = 0
  var lengthWritable = true

  subscript(index: UInt32) -> OwnProperty? {
    if Int(index) < dense.count {
      let value = dense[Int(index)]
      if !value.isEmpty { return OwnProperty(attributes: .defaultData, value: value) }
    }
    return sparse[index]
  }

  mutating func set(_ property: OwnProperty, at index: UInt32) {
    let position = Int(index)
    if property.attributes == .defaultData, sparse[index] == nil {
      if position < dense.count {
        dense[position] = property.value
        return
      }
      if position - dense.count <= Self.maximumHoleRun {
        dense.append(contentsOf: repeatElement(JSValue.empty, count: position - dense.count))
        dense.append(property.value)
        return
      }
    }
    if position < dense.count { dense[position] = .empty }
    sparse[index] = property
  }

  mutating func remove(_ index: UInt32) {
    let position = Int(index)
    if position < dense.count {
      dense[position] = .empty
      while dense.last?.isEmpty == true { dense.removeLast() }
    }
    sparse[index] = nil
  }

  /// Every index that has a property, in ascending order.
  var indices: [UInt32] {
    var indices = dense.indices.filter { !dense[$0].isEmpty }.map { UInt32($0) }
    if !sparse.isEmpty {
      indices.append(contentsOf: sparse.keys)
      indices.sort()
    }
    return indices
  }

  /// Appends every value this store refers to, for the collector, without
  /// building an array of them first.
  func appendReferencedValues(to values: inout [JSValue]) {
    values.append(contentsOf: dense)
    for property in sparse.values {
      values.append(property.value)
      values.append(property.setter)
    }
  }
}
