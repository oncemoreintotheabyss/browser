import JSHeap

/// What one instruction's inline cache holds: where a property was found,
/// for reads, writes, and global names; or, at a `setProperty` whose write
/// added a property, what adding it did.
enum InlineCache {
  case property(CachedProperty)
  case addition(CachedAddition)

  /// The cached property, if the entry is one.
  var property: CachedProperty? {
    guard case .property(let property) = self else { return nil }
    return property
  }
}
