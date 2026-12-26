/// What adding a property did to an object: what an interpreter caches at a
/// site whose write added one (`this.x = x` in a constructor), so the next
/// object of the same shape gets it without walking its prototype chain.
///
/// The validity rule: a receiver of `shapeBefore` and `receiverKind`, still
/// extensible, has no own property with the key. If its prototype chain is
/// the cached one, link by link (each prototype's identity and shape, and
/// null after the last), no prototype has the key either, so [[Set]] adds
/// it as a writable, enumerable, configurable data property: the receiver
/// moves to `shapeAfter`, whose `slot` holds the value.
///
/// Identities are compared from the receiver outwards, so the entry never
/// reads an object no live receiver links to, and needs no tracing.
public struct CachedAddition: Hashable, Sendable, BitwiseCopyable {
  let shapeBefore: UInt32
  let shapeAfter: UInt32
  let slot: UInt32
  let receiverKind: ObjectKind
  let chain: CachedPrototypeChain
}

/// A prototype chain of at most three prototypes, ending in null: a nil
/// link means the chain ended before it.
struct CachedPrototypeChain: Hashable, Sendable, BitwiseCopyable {
  static let maximumLength = 3

  var first: PrototypeLink?
  var second: PrototypeLink?
  var third: PrototypeLink?
}

/// One prototype on a cached chain, and its shape.
struct PrototypeLink: Hashable, Sendable, BitwiseCopyable {
  let object: JSObject
  let shape: UInt32
}

extension JSHeap {
  /// What [[Set]] of `key` on the object, as its own receiver, would do if
  /// it added the key as a data property: the entry for an inline cache.
  /// Nil when it would not (the object or a prototype has the key, or the
  /// object cannot be extended), for an index, for an array, a typed array,
  /// or a proxy, for an object or prototype in dictionary mode, for a chain
  /// of more than three prototypes, and when the addition would take the
  /// object to dictionary mode.
  public mutating func cacheableAddition(_ object: JSObject, _ key: PropertyKey)
    -> CachedAddition?
  {
    let row = objects[object.index]
    guard key.arrayIndex == nil, row.extensible, !row.isDictionaryMode,
      isPlainOnAddition(row.kind), shapes.entry(key, in: row.shape) == nil,
      shapes.propertyCount(of: row.shape) < ShapeTree.maximumProperties,
      let chain = cacheableChain(from: object, key)
    else { return nil }
    let shapeAfter = shapes.adding(key, .defaultData, to: row.shape)
    guard let entry = shapes.entry(key, in: shapeAfter) else { return nil }
    return CachedAddition(
      shapeBefore: row.shape, shapeAfter: shapeAfter, slot: UInt32(entry.slot),
      receiverKind: row.kind, chain: chain)
  }

  /// Adds the cached property to the object with `value` and returns true,
  /// or returns false, changing nothing, on a miss. A hit is exactly what
  /// [[Set]] does on an object with neither the key nor a prototype that
  /// has it.
  public mutating func addCachedProperty(
    _ value: JSValue,
    to object: JSObject,
    _ addition: CachedAddition
  ) -> Bool {
    let row = objects[object.index]
    guard row.shape == addition.shapeBefore, !row.isDictionaryMode,
      row.kind == addition.receiverKind, row.extensible,
      chainMatches(from: object, addition.chain)
    else { return false }
    reserveSlots(shapes.slotCount(of: addition.shapeAfter), of: object)
    objects[object.index].shape = addition.shapeAfter
    setSlot(Int(addition.slot), of: object, to: value)
    return true
  }

  /// Whether [[Set]] adds a named property to an object of this kind the
  /// ordinary way, with no exotic step on the receiver.
  private func isPlainOnAddition(_ kind: ObjectKind) -> Bool {
    switch kind {
    case .boundFunction, .function, .hostFunction, .mappedArguments, .ordinary: true
    case .array, .callableProxy, .environment, .proxy, .typedArray: false
    }
  }

  /// The object's prototype chain, if it is short enough to cache and no
  /// prototype on it has, or could answer for, the key.
  private func cacheableChain(from object: JSObject, _ key: PropertyKey)
    -> CachedPrototypeChain?
  {
    var chain = CachedPrototypeChain()
    var links: [PrototypeLink] = []
    var cursor = objects[object.index].prototype.object
    while let prototype = cursor {
      guard links.count < CachedPrototypeChain.maximumLength,
        let link = cacheableLink(prototype, key)
      else { return nil }
      links.append(link)
      cursor = objects[prototype.index].prototype.object
    }
    chain.first = links.first
    chain.second = links.count > 1 ? links[1] : nil
    chain.third = links.count > 2 ? links[2] : nil
    return chain
  }

  /// The prototype as a cached link, if its shape vouches that it does not
  /// have the key and its kind adds no exotic own keys.
  private func cacheableLink(_ prototype: JSObject, _ key: PropertyKey) -> PrototypeLink? {
    let row = objects[prototype.index]
    switch row.kind {
    case .callableProxy, .environment, .proxy: return nil
    default: break
    }
    guard !row.isDictionaryMode, typedArrayIndex(prototype, key) == nil,
      ownProperty(of: prototype, key) == nil
    else { return nil }
    return PrototypeLink(object: prototype, shape: row.shape)
  }

  /// Whether the object's prototype chain is still the cached one.
  private func chainMatches(from object: JSObject, _ chain: CachedPrototypeChain) -> Bool {
    let first = objects[object.index].prototype.object
    guard linkMatches(first, chain.first) else { return false }
    guard let firstObject = chain.first?.object else { return true }
    let second = objects[firstObject.index].prototype.object
    guard linkMatches(second, chain.second) else { return false }
    guard let secondObject = chain.second?.object else { return true }
    let third = objects[secondObject.index].prototype.object
    guard linkMatches(third, chain.third) else { return false }
    guard let thirdObject = chain.third?.object else { return true }
    return objects[thirdObject.index].prototype.object == nil
  }

  /// Whether a prototype found on the chain is the cached link: both absent,
  /// or the same object, still of the cached shape.
  private func linkMatches(_ found: JSObject?, _ link: PrototypeLink?) -> Bool {
    guard let link else { return found == nil }
    guard found == link.object else { return false }
    let row = objects[link.object.index]
    return row.shape == link.shape && !row.isDictionaryMode
  }
}
