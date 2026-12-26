/// The named properties of an object in dictionary mode: its own table of
/// keys, in creation order, instead of a shared shape.
///
/// An object goes to dictionary mode when it deletes a property, changes a
/// property's attributes, or passes `ShapeTree.maximumProperties`.
struct PropertyDictionary {
  /// Keys in creation order. A deleted key leaves nil until compaction.
  private(set) var keys: [PropertyKey?] = []
  private(set) var properties: [OwnProperty] = []
  private var positions: [PropertyKey: Int] = [:]

  var count: Int { positions.count }

  subscript(key: PropertyKey) -> OwnProperty? {
    guard let position = positions[key] else { return nil }
    return properties[position]
  }

  /// Where `key` is kept: its position in creation order, which stays the
  /// same until the dictionary compacts.
  func position(of key: PropertyKey) -> Int? {
    positions[key]
  }

  /// The property at `position`, if `key` is kept there.
  func property(at position: Int, ifKeyIs key: PropertyKey) -> OwnProperty? {
    guard position < keys.count, keys[position] == key else { return nil }
    return properties[position]
  }

  /// Replaces the value of the property at `position`, which must exist.
  mutating func setValue(_ value: JSValue, at position: Int) {
    properties[position].value = value
  }

  /// Adds a property after every existing one, or replaces an existing one
  /// in place, keeping its position in creation order.
  mutating func set(_ property: OwnProperty, for key: PropertyKey) {
    if let position = positions[key] {
      properties[position] = property
      return
    }
    positions[key] = keys.count
    keys.append(key)
    properties.append(property)
  }

  mutating func remove(_ key: PropertyKey) {
    guard let position = positions.removeValue(forKey: key) else { return }
    keys[position] = nil
    properties[position] = OwnProperty(attributes: [], value: .undefined)
    if keys.count > 8, positions.count < keys.count / 2 { compact() }
  }

  private mutating func compact() {
    var compacted = PropertyDictionary()
    for (key, property) in zip(keys, properties) {
      if let key { compacted.set(property, for: key) }
    }
    self = compacted
  }
}
